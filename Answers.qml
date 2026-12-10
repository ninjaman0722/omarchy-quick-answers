import QtQuick
import Quickshell.Io
import qs.Commons as Commons
import "Engine.js" as Engine

// An answer provider for the Omarchy menu (docs/menu.md, "Answer providers"):
// unit conversions, date math, time zones and colors. The menu does the
// arithmetic itself and asks this after it, on every keystroke.
QtObject {
  id: root

  property var strings: Commons.Translations { directory: Qt.resolvedUrl("i18n") }

  // Current UTC offsets for the zones Engine.js knows, read from the system's
  // tzdata so daylight saving is always right. One bash process, no forks:
  // printf's %(...)T honours a per-command TZ. Prints "<id> <+hhmm> <ABBR>".
  // Fetched when the provider loads, then again when a question comes in and
  // the last read is ten minutes old; nothing runs while the menu is closed.
  // answer() reads zones, so the card updates when they arrive.
  property var zones: ({})
  property real zonesAt: 0

  property var zoneProc: Process {
    property string collected: ""
    stdout: SplitParser {
      onRead: function(data) { root.zoneProc.collected += data + "\n" }
    }
    onExited: {
      var parsed = root.parseZones(root.zoneProc.collected)
      if (parsed.local) {
        root.zones = parsed
        root.zonesAt = Date.now()
      }
    }
  }

  Component.onCompleted: refreshZones()

  function refreshZones() {
    if (zoneProc.running || Date.now() - zonesAt < 600000) return
    zoneProc.collected = ""
    zoneProc.command = ["bash", "-c",
      'printf "local %(%z %Z)T\\n" -1; for z in "$@"; do [[ -f /usr/share/zoneinfo/$z ]] && TZ=$z printf "%s %(%z %Z)T\\n" "$z" -1; done',
      "bash"].concat(Engine.zoneIds())
    zoneProc.running = true
  }

  function parseZones(raw) {
    var out = ({})
    var lines = String(raw || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var m = /^(\S+) ([+-])(\d\d)(\d\d) (\S{1,8})$/.exec(lines[i])
      if (!m) continue
      out[m[1]] = { offset: (m[2] === "-" ? -1 : 1) * (Number(m[3]) * 60 + Number(m[4])), abbr: m[5] }
    }
    return out
  }

  function answer(query) {
    if (Date.now() - zonesAt >= 600000) Qt.callLater(refreshZones)
    var a = Engine.answer(query, new Date(), root.zones)
    // Plain arithmetic is the menu's own.
    if (!a || (a.kind === "number" && !a.unit)) return null
    return {
      text: textFor(a),
      detail: detailFor(a),
      copy: a.kind === "time" ? timeText(a) : a.copy,
      swatch: a.swatch || "",
      // A clock or a day count keeps up while it's on screen.
      live: a.kind === "time" || a.kind === "date" || a.kind === "days"
    }
  }

  function pending(query) {
    var p = Engine.pending(query, new Date())
    if (!p || p.hint === "number") return null
    var key = { unit: "hint.unit", place: "hint.place", date: "hint.date", color: "hint.color" }[p.hint] || "hint.any"
    return strings.t(key)
  }

  function locale() { return Qt.locale(Commons.I18n.formatLocale) }

  function days(n) {
    // Plural rules take the count, not its sign: -1 is "-1 day".
    return strings.tn("days", Math.abs(n)).arg(Commons.I18n.formatNumber(n))
  }

  function dateText(date) { return date.toLocaleDateString(locale(), Locale.LongFormat) }

  function timeText(a) {
    return new Date(2000, 0, 1, a.wall.h, a.wall.mi).toLocaleTimeString(locale(), Locale.ShortFormat)
  }

  // "15 hours", "9 hours 30 min": how far apart two clocks are.
  function gap(minutes) {
    var n = Math.abs(minutes), h = Math.floor(n / 60), mi = n % 60
    var hours = strings.tn("hours", h).arg(Commons.I18n.formatNumber(h))
    var mins = strings.t("minutes").arg(Commons.I18n.formatNumber(mi))
    if (h === 0) return mins
    return mi === 0 ? hours : strings.t("hoursAndMinutes").arg(hours).arg(mins)
  }

  function textFor(a) {
    if (a.kind === "time") return timeText(a)
    if (a.kind === "days") return a.value === 0 && a.fromToday ? strings.t("today") : days(a.value)
    if (a.kind === "date") return dateText(a.date)
    if (a.kind === "color") return a.text
    return Commons.I18n.formatNumber(a.value) + (a.unit ? (a.unitSpace === "" ? "" : " ") + a.unit : "")
  }

  function detailFor(a) {
    if (a.kind === "time" && a.clock) {
      // "what time is it": the full date and the zone.
      return strings.t("dateAndSpan").arg(new Date(a.wall.y, a.wall.mo, a.wall.d, 12).toLocaleDateString(locale(), Locale.LongFormat)).arg(a.abbr)
    }
    if (a.kind === "time") {
      // "Wednesday · Tokyo (JST) · 15 hours ahead"
      var parts = []
      var day = new Date(a.wall.y, a.wall.mo, a.wall.d, 12).toLocaleDateString(locale(), "dddd")
      if (a.dayShift === 1) day = strings.t("nextDay").arg(day)
      else if (a.dayShift === -1) day = strings.t("previousDay").arg(day)
      parts.push(day)
      parts.push(a.local ? strings.t("yourTime").arg(a.abbr) : (a.zone === a.abbr ? a.zone : strings.t("zoneWithAbbr").arg(a.zone).arg(a.abbr)))
      if (a.ahead === 0) parts.push(strings.t("sameTime"))
      else if (a.fromLocal) parts.push((a.ahead > 0 ? strings.t("aheadOfYou") : strings.t("behindYou")).arg(gap(a.ahead)))
      else parts.push((a.ahead > 0 ? strings.t("ahead") : strings.t("behind")).arg(gap(a.ahead)).arg(a.fromZone))
      return parts.join("  ·  ")
    }
    if (a.kind === "days") {
      // The date it lands on, plus weeks and days once the count gets long enough to be hard to picture.
      var n = Math.abs(a.value)
      if (n < 14) return dateText(a.date)
      var weeks = Math.floor(n / 7), rest = n % 7
      var span = strings.tn("weeks", weeks).arg(Commons.I18n.formatNumber(weeks))
      if (rest > 0) span = strings.t("weeksAndDays").arg(span).arg(days(rest))
      return strings.t("dateAndSpan").arg(dateText(a.date)).arg(span)
    }
    if (a.kind === "date") {
      if (a.offset === 0) return strings.t("today")
      return a.offset > 0 ? strings.t("inDays").arg(days(a.offset)) : strings.t("daysAgo").arg(days(-a.offset))
    }
    return a.detail || ""
  }
}
