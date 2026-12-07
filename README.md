# Nook

A cosy pixel-art pet house for iPhone, with home-screen widgets. You start with Miso the cat, invite new friends who knock on the door, and watch them live together. They hang out, play, prank each other, remember everything, and slowly grow their own personalities. There are 12 minigames for earning coins. Pets never die.

<p align="center">
  <img src="docs/store/screens/1-house.png" width="200" alt="The pet house">
  <img src="docs/store/screens/3-new-friend.png" width="200" alt="A new friend arrives">
  <img src="docs/store/screens/4-games.png" width="200" alt="Minigames">
</p>
<p align="center">
  <img src="docs/screens/widgets-day.png" width="620" alt="Home-screen widgets">
</p>

One game, two shells: a single HTML file runs both as the browser preview and inside the iPhone app, with native WidgetKit widgets fed through a shared App Group.

App Store screenshots are in [docs/store/screens](docs/store/screens). The release checklist and listing text are in [docs/app-store.md](docs/app-store.md).

## How it's built

The whole game is a single HTML file, [mockup/look.html](mockup/look.html), and it does two jobs:

- **Preview page:** open it in a browser to see the app and the widgets side by side, with buttons that trigger anything on demand. It runs fast so you can watch things happen, and it doesn't save.
- **The game inside the app:** the iPhone app bundles the same file and runs it full screen, offline, in a web view (`App/GameView.swift`). In the app it saves, catches up on time you were away, and moves at real-life speed. Add `?app=1` to the address in a browser to see the app version.

The app passes two things to the shared App Group: the save file, and widget snapshots (three PNGs plus some text). The native widgets (`Widget/NookWidgets.swift`) display them.

| Folder | What's in it |
|---|---|
| `mockup/look.html` | The game: pets, house, personality engine, minigames, UI. Also the preview page. |
| `mobile/` | **The app that ships.** An Expo app that runs the game in a web view, plus the native widget (`targets/widget`). It's built on EAS, like Tickr. |
| `App/` | The same app shell as a plain Xcode project, for building with Xcode instead. Includes the icon asset catalog. |
| `Widget/` | The small, medium and large home-screen widgets. |
| `Shared/` | File locations and the widget data model, used by both targets. |
| `project.yml` | XcodeGen spec that `Nook.xcodeproj` is generated from (`xcodegen generate`). |
| `tools/` | `make_icon.py` (app icon) and `store_screens.sh` (App Store screenshots). |
| `docs/` | Store listing, privacy policy, screenshots, design notes. |
| `PetCore/` | The first, fully native Swift version of the game (pets and widgets only). The app doesn't use it anymore. It's kept for reference. |

## Running it

- **In a browser:** open `mockup/look.html`.
- **On an iPhone or the App Store:** `cd mobile && npm run build:ios`, then use Transporter or `npm run submit:ios`. The full checklist is in [docs/app-store.md](docs/app-store.md).

## Testing tricks (preview page)

The address bar takes a few test switches:

- `?nogift` skips the daily gift.
- `bed=0` turns off "sleep when I sleep".
- `pt=600` sets the pet clock to 10:00.
- `add=dog,bunny` moves pets in straight away.
- `seq=knock,1,open,5` runs actions and fast-forwards that many seconds.
- `sheet=friends` opens a sheet.
- `app=1` shows the app version.
