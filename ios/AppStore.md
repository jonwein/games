# App Store listing

What to enter in App Store Connect (appstoreconnect.apple.com → Apps → Daily Games: Play and Share). Character
limits are in brackets. The home screen name stays "Daily Games" whatever the store name is.

## New app

Created Dec 2, 2026 (Apple ID 6842100387). "DailyGames" was already taken.

- **Platform:** iOS
- **Name** [30]: Daily Games: Play and Share
- **Primary language:** English (U.S.)
- **Bundle ID:** com.jonwein.dailygames
- **SKU:** dailygames

## App information

- **Subtitle** [30]: All your daily games, one text
- **Category:** Utilities. Secondary: Entertainment.
- **Content rights:** No, it doesn't contain, show, or access third-party content. (It opens game websites like a browser does.)
  After Done in that dialog, click Save at the top of App Information, or the answer is lost.
- **Age rating:** answer None or No to everything except **Unrestricted Web Access: Yes**. You can add any link as a game, so the app can open any website. Apple gives that its highest age rating. Saying No risks a rejection.
- **Privacy Policy URL:** https://jonwein.com/DailyGames/privacy.html

## App privacy

- **Data collection:** No, we do not collect data from this app. This shows as "Data Not Collected".

## Pricing

- Free, in every country except China mainland. Apple won't take an app for review in China mainland without a
  Security Assessment and an AI-content (AIGC) declaration, so it was removed from availability on Dec 3, 2026.

## Version 1.0

**Promotional text** [170]:

> Every daily game you play, in one list. Play them, then send all your results to your friends in a single message.

**Description** [4000]:

> Play your daily games, then send all your results to the group chat in one message.
>
> If you and your friends trade scores from a handful of daily puzzle, word, and music games, Daily Games keeps them in one place:
>
> • Tap a game to play it. When you tap Share at the end, your result lands in your list on its own.
> • Played somewhere else? Copy the result and tap Paste. Daily Games works out which game it's from.
> • When you're done, tap Send to share every result as one message.
>
> Open the app every day to keep your streak going. A home screen widget shows what's left today, and an optional reminder nudges you in the evening if you still have games to play.
>
> Add any daily game by its link, put your list in any order, and rename games however you like. A fresh list starts every day.
>
> No accounts, no ads, no tracking. Your games and results stay on your phone.
>
> Daily Games isn't affiliated with any of the games it opens.

**Keywords** [100, commas, no spaces after them]:

> puzzle,scores,results,share,group chat,friends,trivia,word,music,crossword,streak,tracker,combine

Leave out other games' names: Apple rejects keywords that are someone else's trademark.

- **Support URL:** https://github.com/jonwein/DailyGames/issues
- **Marketing URL** (optional): https://jonwein.com/DailyGames/
- **Copyright:** 2026 [your name]

**Screenshots:** the required slot is "iPhone with Dynamic Island (medium display)", the 6.1" and 6.3" iPhones. Use
1206 × 2622 (or 1179 × 2556), 3 to 10 of them: the version page → App Previews and Screenshots, or Media Manager.
6.9" shots (1320 × 2868) are optional and don't fit that slot; `sips -z 2622 1206` resizes them.

## App Review

- **Sign-in required:** No
- **Contact information:** your name, phone, and email
- **Notes:**

> Daily Games helps people who play several daily web games share all of their results in one message.
>
> To try it:
> 1. Tap a game in the list, for example Perceptle. It opens in the app's browser.
> 2. Play it, then tap the game's own Share button. The browser closes and the result appears in the list.
>    Shortcut: copy a result such as "Spotle #800 ⬜⬜🟩" and tap Paste.
> 3. Tap Send to share all of today's results as one message.
> 4. Tap Edit to add a game by its link, or to reorder or remove games.
>
> Games that have their own app installed open in that app, as their links do from Safari.
>
> The app opens each game's public website like a browser and only reads the text a game shares or copies. It isn't affiliated with any of the games. No account is needed.
>
> Advertising: Daily Games has no ads and no ad code. Some game websites it opens show their own ads; those come from the websites, not the app.
>
> No accounts: Daily Games has no sign-in, so there's no demo account to give. The starter games (Perceptle, Daily Tens, Songless and Spotle) can all be played without signing in.

Apple's automated check flagged 1.0 for advertising on Dec 7, 2026, because some game websites show ads. Leave
**Advertising** at No on the age rating and keep the line above in the notes.

On Dec 11, 2026 App Review rejected 1.0 (build 2) again: 5.1.2(i) for cookie prompts on game websites, 4.3(a) spam
(too like other apps), and 2.1(a) for parts it couldn't reach without an account. Build 4 dropped Krillion and the
NYT Mini from the app's starter games, and the reply explained that the app has no website, accounts, or tracking
and was written from scratch. Keep starter games to ones that need no sign-in and show no cookie prompts.

## Uploading the build

In Xcode: open `ios/DailyGames.xcodeproj`, choose Any iOS Device, then Product → Archive → Distribute App → App
Store Connect → Upload. Raise `CURRENT_PROJECT_VERSION` in `project.yml` for each new upload, and
`MARKETING_VERSION` for each new release. Once the build has processed, pick it under the version and tap Add for
Review.
