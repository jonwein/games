# Daily Games for iOS

A native SwiftUI version of the web page in `../index.html`. It has the same list, matching, and combined message, but games open inside the app. When a game shares or copies its result, the app catches it, closes the game, and adds the result, so there's nothing to copy and paste. Paste is still there for games played somewhere else.

## Run it

1. `open ios/DailyGames.xcodeproj` (Xcode 26).
2. Pick your iPhone as the destination and press Run. The team is set to 9S7P8G455A in `project.yml`, and the bundle ID is `com.jonwein.dailygames`.

It runs on iOS 17 and later, iPhone only, in portrait.

The Xcode project is generated from `project.yml` by [XcodeGen](https://github.com/yonaskolb/XcodeGen). After adding or moving files, run `xcodegen generate` in `ios/`.

## How it's put together

- `DailyGames/Model/Matching.swift` is a function-for-function port of the matching in `index.html`: which game a result is from, guessing a new game's name and link, and stripping links to compare results. `JS.swift` reproduces the bits of JavaScript regex and URL behavior that logic relies on.
- `DailyGames/Model/Store.swift` holds the list and today's results, the equivalent of `handleText`, `add`, `addNew` and friends. Everything is saved in UserDefaults on the device, separately from the website's list.
- Tapping a game opens it the way the website would: in the game's own app if it has one (the NYT's games open in NYT Games, whose Share gives the full result rather than the web page's bare link), with Paste nudged when you come back. Other games open in the in-app browser.
- `DailyGames/Views/GameBrowser.swift` is the in-app browser. `Resources/Capture.js` runs in every game page before the game's own scripts. It hooks `navigator.share`, `navigator.clipboard` and `document.execCommand("copy")`, and passes what the game shares or copies back to the app. A share that doesn't look like a result (no number or emoji) goes to the normal share sheet.
- `Resources/Touch.js` makes game pages act like an app: quick taps don't zoom in, and taps don't select text, flash, or pop up a menu, except in text fields. The keyboard covers the page rather than shrinking it, as in Safari; a page squeezed shorter than it is wide looks like landscape, and some games (Songless) then ask you to rotate the phone.
- `DailyGames/Views/ContentView.swift` is the main list, Edit mode, and the Paste/Send bar. Paste uses the system paste control, so iOS doesn't ask "Allow Paste?" each time. The control draws nothing when its label doesn't fit, so at the largest text sizes the bar stacks its buttons.
- Streaks: the store counts the days in a row with every game done (`Streak`), shown above the list from two days on.
- `DailyGamesWidget/` is the home and lock screen widget: today's count, what's left, and the streak. The app saves a `Progress` snapshot (`DailyGames/Model/Progress.swift`, built into both) to the `group.com.jonwein.dailygames` App Group, and the widget starts a fresh day at midnight on its own. `App/Sync.swift` updates the snapshot and the widget whenever progress changes.
- History (the clock button) keeps each finished day's results (`PastDay`, archived when the day rolls over) to read or send again, and per-game stats: days played, streak, and best and average for results with a time or a score (`Model/Stats.swift`).
- After a result lands, its toast offers to play the next unplayed game. Back from a game without its result, if the clipboard has changed since the game opened, a card offers to paste it. Checking the change count doesn't read the clipboard, so iOS doesn't ask about pasting. Finishing the last game sets off confetti (not with Reduce Motion).
- Send to: pick your group chat's members in Edit (`Views/Messages.swift`, through the Contacts picker, which needs no permission), and Send opens Messages addressed to them with the message filled in. Touch and hold Send for the share sheet. With nobody picked, or where Messages can't send (the simulator), Send is the share sheet.
- The daily reminder, turned on in Edit, schedules local notifications for the next ten days (`Model/Reminder.swift`). Today's names the games still to play and goes away once they're done. They stop if the app isn't opened for ten days.

## Keeping the matching in step with the web version

The matching logic now lives in two places. To check they still agree after changing `index.html`:

```sh
node ios/Tools/make_fixtures.mjs     # runs the web version's matching over sample results
swift test --package-path ios        # checks the Swift port gives the same answers (no simulator needed)
```

`make_fixtures.mjs` writes `DailyGamesTests/Fixtures/parity.json`. ParityTests fails on any sample result the two versions read differently. To cover a new case, add a sample to `TEXTS` or `scenarios` in the script.

## Tests

- `swift test --package-path ios` runs the model tests (ParityTests, StoreTests, ProgressTests, HistoryTests) on the Mac in a second or two.
- ⌘U in Xcode runs those plus CaptureTests, which loads pages in a real web view and checks each way of sharing and copying is caught, TouchTests, which checks pages stop zooming and selecting, and PlayFlowTests, a UI test that taps a game, taps Share in it, and checks the result lands on the list.

In Debug builds, a few launch environment variables help tests and screenshots: `DAILYGAMES_TEST_GAMES` (a JSON game list to start from, kept apart from the real one), `DAILYGAMES_TEST_RESULTS` (today's results to go with it, as `{"game id": "result"}`), `DAILYGAMES_TEST_STREAK` (a streak of that many days through yesterday), `DAILYGAMES_TEST_PAST` (past days, as JSON `[PastDay]`), `DAILYGAMES_TEST_FRIENDS` (who Send goes to, as JSON `[Friend]`), `DAILYGAMES_TEST_OPEN` (a game ID to open at launch), `DAILYGAMES_TEST_EDIT` (start in Edit), `DAILYGAMES_TEST_PASTE` (text to paste at launch), `DAILYGAMES_TEST_OFFER` (a game ID to offer pasting for), and `DAILYGAMES_TEST_HISTORY` (`days` or `games`, to open History).

`swift ios/Tools/make_icon.swift <path>` redraws the app icon from the touch icon's design.
