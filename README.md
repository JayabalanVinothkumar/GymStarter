# First Rep

A phone app for people starting at the gym: what to prepare, what to buy, what to do on day one, and a plan that adapts to the person.

Plain HTML, CSS and JavaScript. No build step, no accounts, no tracking. Works offline once installed.

## Use it on your phone
Open **https://jayabalanvinothkumar.github.io/GymStarter/**

- **iPhone or iPad (Safari):** tap Share, then Add to Home Screen. On newer versions Share can be behind the three dots.
- **Android (Chrome):** tap Add to home screen on the first page, then Install.

Install first, then make your plan in the installed app. On iPhone the home screen app does not share data with Safari. If you already made a plan in the browser, move it with Me > Backup.

## Release
GitHub Pages serves the root of `main`. On every release, raise `V` in `sw.js`, or phones keep the old files. Phones download a release the next time the app opens and show it the time after that.

## Files
| File | What it does |
|---|---|
| `js/data.js` | Exercises, shopping list, day-one guide, German phrases, meals |
| `js/coach.js` | Plan, next weights, safety limits, food targets, guide messages |
| `js/figures.js` | The moving figures |
| `js/store.js` | Saving, backup, restore |
| `js/pwa.js` | Installing on the phone, registering offline support |
| `sw.js` | Offline copy of the app |
| `manifest.webmanifest` | Name, icons and colours of the installed app |
| `js/app.js` | Screens and taps |
| `tests/` | Run with `node --test tests/*.test.js` |

## Data
On GitHub Pages, everything stays in the phone's browser storage. Move data between addresses with Me > Backup.

## Limits built in
- No weight-loss goal under 18 or below a BMI of 18.5, and no target below the healthy range.
- No food numbers for minors, people who report a health point, or people who are underweight.
- Anyone who reports a health point gets easy cardio only until they confirm a doctor cleared them.
- First weights are a cautious guess, not a measurement.

Font: Barlow, SIL Open Font License 1.1.
