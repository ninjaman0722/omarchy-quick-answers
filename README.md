# Quick answers

Unit conversions, date math, time zones and colors in the Omarchy menu's answer card. The menu does arithmetic itself (`8 + 3`); this plugin answers the rest:

- Units: `5 mi in km`, `350f to c`, `8 oz to cups`, `1 gib to mb`
- Dates: `days until christmas`, `days between monday and friday`, `in 3 weeks`, `what day is jul 4`
- Time zones: `time in tokyo`, `3pm london in tokyo`, `9am est in my time`
- Colors: `#ff8800` (rgb and hsl, with a swatch)

Tab or Ctrl+Enter copies the answer. Everything is computed locally and nothing touches the network. Time zones read each zone's current offset from the system's tzdata with one `bash` `printf` call when the plugin loads, and again at most every ten minutes while you're asking questions, so daylight saving is always right. A clock or a countdown keeps up while it's on screen.

## Requires

The menu's answer providers, from [omacom/omarchy#21333](https://github.com/omacom/omarchy/pull/21333). Without them the plugin installs but nothing asks it anything.

## Install

```bash
omarchy plugin add https://github.com/ninjaman0722/omarchy-quick-answers.git --enable
```

## Notes

Holiday names and zone abbreviations are English and US-leaning: `est` means New York's clock, `thanksgiving` the US one. Strings are translatable through `i18n/`; only English ships so far.

`node test.js` runs the parser tests.

## License

MIT
