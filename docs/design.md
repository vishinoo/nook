# Nook: design notes

> These are the notes from the first native build (then called Pixel Pets). The game has moved on a lot since then: it now lives in `mockup/look.html`, and the current state is in the README and the notes at the bottom of that page. The original decisions below still hold: no dying, sick and sad instead, food costs coins, and a 5-coin daily gift.

## What it is

An iPhone virtual pet with a cosy, low-pressure feel. The pixel look follows the original HTML look test (`mockup/look.html`), recoloured in pastel green with animal characters. Home-screen widgets come in three sizes: small shows the pet, medium shows the pet and its stats, and large shows the whole house with every pet.

## Decided with the owner

- Built for iPhone first.
- Pets never die. Neglect leads to sick (thermometer in the mouth) and sad.
- Pets need food, which you buy with coins. A daily login gift of 5 coins is roughly enough to keep one pet at medium.
- Hats and accessories are sold in a shop.
- Several pets can live together and interact.
- Animal-themed pets on a lighter, pastel green screen.
- Coming later: WarioWare-style minigames to earn money, and home upgrades with an Animal Crossing-like view.

## Approach

SwiftUI plus WidgetKit, with all shared code in a local Swift package (`PetCore`) used by both the app and the widget extension. Home-screen widgets have to be native, so cross-platform frameworks would still need this native layer. They'd only add a second stack.

- **Pixel art** is written as character grids and drawn into a `PixelBuffer`. `PixelScreen` renders the buffer as a dotted LCD. The same buffer code draws the app and the widgets.
- **The rules** live in `Engine` as pure functions over a `GameState` value, so they're easy to test and the app and widget can't disagree.
- **Saving** goes through one JSON blob in an App Group `UserDefaults`. The app writes it; the widget only reads it and simulates forward.

## Calls made during the build (open to change)

- Four starter animals: Miso the cat, Bun the bunny, Pickle the frog and Honey the bear. You pick one on first launch and adopt the others for 25 coins each, up to 4 pets.
- Prices: apple 1, rice ball 2, fish 3, cake 4, medicine 3. Hats: beanie 8, bow 10, party hat 12, crown 30.
- Decay rates per hour while awake (and asleep): hunger 3 (1), happy 2.5 (0.5), clean 2 (0.5). Health drops 5 per hour while neglected. A pet is sick below 40 health.
- Automatic bedtime runs 22:00 to 07:00. There are no notifications yet.
- Play adds 20 happiness until minigames exist.
- No interactive widget buttons yet. Tapping a widget opens the app.
