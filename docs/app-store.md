# Nook: App Store release kit

Everything for version 1.0 is here. The app is built with EAS (Expo's cloud builds) and uploaded with Transporter, so Xcode isn't needed.

## What's ready in this repo

| Thing | Where |
|---|---|
| The app to ship (Expo, built on EAS) | `mobile/` |
| App icon, 1024×1024 and opaque | `App/Assets.xcassets/AppIcon.appiconset/AppIcon.png` (rebuild with `python3 tools/make_icon.py`) |
| Launch screen | Plain background in the game's frame colour (`LaunchBackground` in the asset catalog) |
| Screenshots for 6.9" iPhones, 1320×2868 | `docs/store/screens/` (rebuild with `tools/store_screens.sh`) |
| Privacy manifests | `App/PrivacyInfo.xcprivacy` and `Widget/PrivacyInfo.xcprivacy`: no tracking, no data collected |
| Export compliance | `ITSAppUsesNonExemptEncryption = NO` in Info.plist, so no encryption questions on upload |
| Version | 1.0.0 (build 1), set in `project.yml` |
| Privacy policy text | `docs/privacy-policy.md` (it needs to be hosted at a public URL) |

## The listing

**App name (shown on the App Store, 30 characters max):** `Nook: Pixel Pet House`
**Name on the home screen:** Nook

The plain name "Nook" is very likely taken on the App Store, because Barnes & Noble's NOOK reading app already exists. "NOOK" is also their registered trademark, and Animal Crossing uses "Nook" for its shopkeeper characters. A longer store name avoids the clash on the store. A quick trademark check before launch would still be sensible.

**Subtitle (30 max):** `A cosy house full of pixel pets`

**Promotional text (170 max):**
Invite pets to your little pixel house, then watch them hang out, play, prank each other and make friends. Peek in any time from your home screen.

**Description:**

> Nook is a tiny pixel house full of pets that live their own lives.
>
> Start with Miso the cat. Earn coins, invite a new friend, and wait for the knock at the door. You won't know who it is until they walk in. Collect all six: a cat, a bunny, a frog, a bear, a dog and a penguin.
>
> Your pets have personalities that grow. Every hug, game, prank and shove is remembered, and over time it shapes who they love, who they're wary of and who they become. They throw tea parties, watch TV on the sofa, give piano concerts, paint pictures for the walls, go for walks, gossip, get jealous and make up.
>
> Look after them: feed them, clean up after them, put them to bed. Nobody ever dies. A neglected pet just gets a bit sick and sad until you make it right.
>
> Play 12 quick minigames around the house to earn coins: fishing, cooking (6 recipes), the stick dojo, weightlifting, penalty kicks, a dance party, tax day, vacuuming, spider squishing, hide and seek and more.
>
> The house runs on its own clock (a pet day passes every 20 minutes), and your pets can go to sleep when you do. Add a widget to see what they're up to without opening the app.
>
> No ads. No accounts. No data collected.

**Keywords (100 characters, comma-separated):**
`virtual pet,tamagotchi,pixel,cozy,cute,pets,house,widget,minigames,cat,bunny,dog,idle,retro,friends`

**Category:** Games, with Simulation as the primary and Casual as the secondary.
**Price:** your choice. Free with no in-app purchases is simplest; there's no payment code in the app.

**Age rating questionnaire:** answer honestly. The only thing to flag is that pets occasionally shove each other (one falls over, sees stars, then gets up cross), and the dojo has a pet sparring with a wooden practice dummy. That's "Cartoon or Fantasy Violence: Infrequent/Mild", which Apple currently rates **9+**. Everything else is "None".

**App Privacy ("nutrition label"):** Data Not Collected.
**Support URL** and **Privacy Policy URL:** both required. Any public page works, such as a GitHub Pages site, a Notion page or a simple website. Host `docs/privacy-policy.md` there.

**Screenshots:** upload the six in `docs/store/screens/` for the 6.9" display size. App Store Connect scales them down for smaller iPhones.

## Building and shipping (EAS, the same way as Tickr, no Xcode)

The app to ship is the Expo project in `mobile/`. EAS builds it on Expo's Macs; you only upload the result.

- **App ID:** `com.vishnukrish.nook`
- **Widget ID:** `com.vishnukrish.nook.widget`
- **App Group:** `group.com.vishnukrish.nook`

1. **One-time setup:** add your Apple Team ID to `mobile/app.json` as `"appleTeamId": "XXXXXXXXXX"` inside `"ios"`. It's on developer.apple.com → Account → Membership details. The widget plugin needs it to sign the widget.
2. **Build:** `cd mobile && npm run build:ios`. This packs the latest `mockup/look.html` into the app, then starts the EAS build.
   - The first time, EAS asks to create an Expo project for Nook. Say yes.
   - It then asks you to log in to Apple, and creates both IDs, the App Group and the provisioning profiles.
3. **Upload:** either `npm run submit:ios`, or download the `.ipa` from the build page and drop it into **Transporter**, as you did for Tickr.
4. **App Store Connect:** create the app (Apps → +) with bundle ID `com.vishnukrish.nook` and the listing text above, and upload the screenshots. Then test it in **TestFlight** and submit for review.

When you change the game, bump `ios.buildNumber` in `mobile/app.json` (and `version` for a new release), then run `npm run build:ios` again.

On TestFlight, check:
- the pixel font shows
- closing and reopening keeps your pets, coins and diary
- all three widget sizes fill in about a minute after opening the app

`Nook.xcodeproj` and the `App/`, `Widget/` and `Shared/` folders are the same app as a plain Xcode project. They're only needed if you ever build with Xcode instead of EAS.

## Known limits of 1.0

- Widgets show the latest snapshot the app sent. While the app is closed, the pets in the widget don't move or get hungrier until you open the app again.
- There's no iCloud sync. The house lives on one phone.
- The game is one HTML file running in a web view. That's normal for games, and it works fully offline.
