# Dead Hollow

**An offline, top-down zombie survival game by Ak Games** · Godot 4.7.2 · Android ARM64

[**Download Dead Hollow 1.2.0 for Android (.apk)**](https://raw.githubusercontent.com/akhilbehara999/Dead-Hollow/downloads/Dead-Hollow-1.2.0-ARM64.apk) · [Release notes](https://github.com/akhilbehara999/Dead-Hollow/releases/tag/v1.2.0) · [Report a bug](https://github.com/akhilbehara999/Dead-Hollow/issues)

A radio transmission is the first sign that Mira survived. As Kai, follow her trail from a makeshift shelter to the frozen slopes of Frostpeak. Keep enough food and water for the journey, bring survivors home, and prepare for a boss raid every ten days.

![Kai approaches Frostpeak Lodge in the snow on Day 50](docs/Landmark3.jpg)

## Install on Android

Requires **Android 7.0 or later** and a **64-bit ARM device** (`arm64-v8a`). The game runs in landscape orientation and works offline.

1. Tap **Download Dead Hollow** above on your phone.
2. Open the APK from Downloads. If Android asks, allow this browser or file manager to install apps from this source.
3. Tap **Install**, then **Open**. You can turn the installation permission off again afterward.

Upgrading from the signed 1.1.0 build? Install over the existing app to keep local progress. Uninstalling can erase your saves.

<details>
<summary>Verify the APK</summary>

| Property | Value |
| --- | --- |
| Application ID | `com.akgames.deadhollow` |
| Version | 1.2.0 (4) |
| APK SHA-256 | `ba6defce6378cdf33109c2b29d83d2b1e0695ecd91eb458fd6be9fe75703000d` |

</details>

## Your first run

- **Claim the tent** beside the campfire. Enter it again to access storage. The first 24 spaces are shared across your camps for the current run.
- **Open the Field Journal** with the book icon. Track a destination, search its supply cache and check the story station for clues. Missed objectives remain available.
- **Build a reserve.** The crafting grid shows six recipes and highlights missing ingredients. Three timber and two scrap add a chest with 24 more storage spaces.
- **Escort a survivor home** to unlock trading. At camp, compare what you give and receive before confirming a deal.
- **Prepare for Day 10.** During a boss raid, houses and the spawn shelter are locked. Finish the seven-chapter campaign to unlock Endless Survival.

| Field Journal | Crafting | Camp trading |
| --- | --- | --- |
| ![Tracking the lost convoy](docs/Journey.jpg) | ![Chest recipe and required materials](docs/CraftGrid.jpg) | ![Trading scrap for supplies](docs/Barter.jpg) |

Choose Easy, Normal or Hard. Enemy groups grow as the days pass. Death ends the current run, while coins, store purchases and unlocked modes stay on your device.

## Controls

| Action | Mobile | Keyboard |
| --- | --- | --- |
| Move | Drag the left stick | WASD or arrow keys |
| Interact | Gold action prompt | F |
| Dash / heal | Double arrow / green cross | Space / E |
| Backpack / journal / map | Backpack / book / minimap | B / J / M |
| Drive | Steering wheel or arrows and pedals | W/S and A/D |
| Pause | Pause icon | Esc |

Combat targets nearby enemies automatically. Adjust control sizes, steering, difficulty and music in Settings.

## Run from source

Install **Godot 4.7.2 Standard**. Clone this repository and import `project.godot` in the project manager. Press **F5** to start, or run the following from a terminal with Godot on your PATH.

```sh
git clone --single-branch https://github.com/akhilbehara999/Dead-Hollow.git
cd Dead-Hollow
godot --headless --import
godot
```

### Android export

Install the matching Godot export templates and configure the JDK and Android SDK using the [Godot Android export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html). The included Android preset exports an unsigned ARM64 build.

```sh
godot --headless --export-release Android ../unsigned.apk
zipalign -P 16 -f 4 ../unsigned.apk ../aligned.apk
apksigner sign --ks /path/to/your.keystore --out ../Dead-Hollow.apk ../aligned.apk
apksigner verify --verbose ../Dead-Hollow.apk
```

Use your own private signing key. A build signed with another key cannot update the official APK in place.

### Tests

These scripts create and modify saves. Use isolated user data. On Linux, run the following from the imported project directory. The inventory test needs a graphical display.

```sh
HOME=$(mktemp -d) godot --headless --script tests/campaign.gd
HOME=$(mktemp -d) godot --headless --script tests/camp.gd
HOME=$(mktemp -d) godot --script tests/inventory.gd
```

### Project layout

| Path | Responsibility |
| --- | --- |
| `Hollow.tscn`, `Game.gd` | Main scene, controls, survival systems and inventory |
| `Frontier.gd`, `Campaign.gd` | World generation, landmarks and chapter progression |
| `Display.gd`, `AtlasData.gd` | Rendering, sprite regions and touch UI |
| `Progress.gd` | Local saves, wallet and store upgrades |
| `Dialogue.gd`, `art/`, `sounds/` | Prologue timing, artwork, dialogue and music |

## Credits

Developed by **Ak Games** with [Godot Engine](https://godotengine.org/license/). Artwork was generated for Dead Hollow. The soundtrack includes the original loop *First Light*. English dialogue was synthesized with Piper using the Ryan and Lessac medium voices. [Anton](art/anton-license.txt) is distributed under the SIL Open Font License 1.1.
