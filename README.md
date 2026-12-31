# First Rep

A phone app for people starting at the gym: what to prepare, what to buy, what to do on day one, and a plan that adapts to the person.

It has 80 exercises: at home without equipment, with dumbbells, or in the gym. You learn each one from a 3D figure you can turn, zoom, slow down and pause. Resting muscles are red, working ones turn gold, arrows show the way, and a tap shows one muscle on the bones. One button switches to a dressed man or woman.

The plan follows your goal, equipment, experience and days. See 12 weeks ahead with the sets per muscle, swap exercises, share a week as a picture or print it all. Tap a muscle on the body to get exercises, a warm-up and a stretch. Log in kilograms or pounds, also by hand, and follow your streak and your estimated one-rep max. It shows which muscles work and how hard, and Your muscles shows what you trained in the last 7 days. You drag the pin on the weight stack, pack a 3D gym bag, and walk through the gym before day one. Every workout puts plates on your barbell.

Made with Flutter for the web. No accounts, no tracking. Works offline once installed.

## Use it on your phone
Open **https://jayabalanvinothkumar.github.io/GymStarter/**

- **iPhone or iPad (Safari):** tap Share, then Add to Home Screen. On newer versions Share can be behind the three dots.
- **Android (Chrome):** tap Add to home screen on the first page, then Install.

Install first, then make your plan in the installed app. On iPhone the home screen app does not share data with Safari. If you already made a plan in the browser, move it with Me > Backup.

## Release
GitHub Pages serves the root of `main`, so the built app is in the root and its source is in `app/`. To release:

1. Change the source in `app/`.
2. Run `app/tool/release.sh` with Flutter 3.50 or later on the PATH. It runs the tests, builds, and replaces the built files in the root.
3. Commit everything and push to `main`.

Do not edit the built files by hand. Phones download a release the next time the app opens and show it the time after that.

## Files in `app/`
| File | What it does |
|---|---|
| `lib/data.dart` | Exercises, shopping list, day-one guide, German phrases, meals |
| `lib/more.dart` | The second set of exercises, with their muscles and equipment |
| `lib/guides.dart` | Warm-ups, stretches, questions and the reading shelf |
| `lib/coach.dart` | Plan, next weights, safety limits, food targets, guide messages |
| `lib/store.dart`, `lib/state.dart` | Saving, backup, restore, the workout in progress |
| `lib/three/` | The 3D scenes: trainer and machines, barbell, bag, gym |
| `lib/muscles.dart` | Which muscles each exercise works, and what that does for you |
| `lib/screens/` | The pages |
| `web/bridge.js` | Installing, sound, keeping the screen on, files |
| `web/sw.js` | Offline copy of the app |
| `assets/body/` | The sculpted man and woman and the muscle map, built with `tool/bodies/`, and the bones, built with `tool/anatomy/` |
| `assets/surface/`, `assets/materials/` | What things are made of: pictures of the surfaces, the studio light and the shaders for muscle and for the dressed people. Built with `tool/surfaces/` |
| `assets/moves/` | Small pictures of each exercise, taken from the 3D scenes |
| `tool/preview.dart` | Shows one 3D scene on its own |
| `test/` | Run with `flutter test` |

## Data
On GitHub Pages, everything stays in the phone's browser storage. Move data between addresses with Me > Backup.

## Limits built in
- No weight-loss goal under 18 or below a BMI of 18.5, and no target below the healthy range.
- No food numbers for minors, people who report a health point, or people who are underweight.
- Anyone who reports a health point gets easy cardio only until they confirm a doctor cleared them.
- First weights are a cautious guess, not a measurement.
- How hard an exercise works each muscle is the usual role of that muscle, not a measurement.

## Credits
Anatomy: BodyParts3D, © The Database Center for Life Science, licensed under CC Attribution 4.0 International. Modified by [open-anatomy-3d](https://github.com/MervinR07/open-anatomy-3d) (CC BY 4.0) and for this app, see `app/tool/anatomy/`.

Bodies, face muscles and eyes: shaped from MakeHuman files (CC0 1.0), see `app/tool/bodies/`.

Light: the studio panorama studio_small_09 from [Poly Haven](https://polyhaven.com) (CC0 1.0), see `app/tool/surfaces/`.

Font: Archivo, SIL Open Font License 1.1.
