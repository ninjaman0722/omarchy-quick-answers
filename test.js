// node test.js: the parsing cases that broke while this was built.
process.env.TZ = 'America/New_York'
const assert = require('assert')
const E = require('./Engine.js')
const now = new Date(2026, 11, 1, 14, 30)
const zones = { local: { offset: -300, abbr: 'EST' } }
const value = (q, z = zones, at = now) => { const a = E.answer(q, at, z); return a ? a.value : null }
const cases = [
  [value('5 mi in km'), 8.04672, 'units convert'],
  [value('8oz to cups'), 1, 'ounces next to cups are fluid ounces'],
  [E.answer('8 oz to cups', now, zones).unit, 'cup', 'one cup is not "1 cups"'],
  [value('days between monday and friday'), 4, 'a weekday range counts forward'],
  [value('days until christmas'), 24, 'holidays count down'],
  [E.answer('days until constructor', now, zones), null, '"constructor" is no holiday'],
  [E.answer('in 99999999 years', now, zones), null, 'a date past what a Date can hold is no answer'],
  [E.answer('9am in london', new Date(2026, 6, 15, 12), { local: { offset: -240, abbr: 'EDT' }, 'Europe/London': { offset: 60, abbr: 'BST' } }).wall.h, 14, 'time zones use the offsets in force'],
  [E.answer('#ff8800', now, zones).swatch, '#ff8800', 'a hex color has a swatch'],
  [E.pending('days until chr', now).hint, 'date', 'a holiday being typed is pending'],
  [E.answer('4k themes', now, zones), null, 'an app name is not a question'],
]
let failed = 0
for (const [got, want, name] of cases) {
  try { assert.deepStrictEqual(got, want); console.log('ok - ' + name) } catch (e) { failed++; console.log('not ok - ' + name + ': got ' + JSON.stringify(got)) }
}
process.exit(failed ? 1 : 0)
