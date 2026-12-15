# Goblins Take All

Sneak into a seaside village as a goblin in an oversized sweater. In **The Apple Heist**, follow the gold diamond to the market, steal the apples and make it back to the flagged dock before the guards catch you.

![The goblin arrives at the island dock beside a red rowboat and a beach campfire.](docs/screenshots/landing.jpg)

| Steal the apples | Lose the guards |
| --- | --- |
| [![The goblin crouches beside the market stall with the prompt to steal apples.](docs/screenshots/apple-stall.jpg)](docs/screenshots/apple-stall.jpg) | [![The goblin runs past two villagers as guards chase her down a cobbled street.](docs/screenshots/getaway.jpg)](docs/screenshots/getaway.jpg) |
| Crouch near the stall and press **E** when the prompt appears. | Break line of sight behind a cottage or hide in a flowering bush. |

## Play

Run the main scene in Godot 4.7.2, or serve the web export over HTTP and play in a desktop browser with WebGL 2. For example, run `python -m http.server 8065 --bind 127.0.0.1 --directory ../web` from this folder and open [the local game](http://127.0.0.1:8065/). You can also serve the contents of `Goblins-Take-All-web.zip` with a static HTTP server. The browser requires HTTP to load the WebAssembly files.

| Input | Action |
| --- | --- |
| WASD | Move relative to the camera |
| Shift | Hold to run while standing |
| Ctrl | Toggle crouch. Tap once, then release before moving. Tap again to stand. |
| Space | Jump, including onto crates and barrels |
| Drag or left and right arrows | Orbit the camera |
| Wheel | Zoom |
| E | Take the apples when within reach |
| Q | Hide or show the controls strip |
| Tab | Pause or resume |
| R / N | Retry this island or generate a new one |

After capture, Space retries. After escape, Space generates another island. The counter at bottom right shows the game's measured frames per second.

Each seeded island has eight to ten timber cottages, cross streets, a market, orchards, and a sandy shoreline. Six villagers and three officers patrol the streets after you first move or jump. Being seen raises notoriety. Running increases detection range. Crouch in a flowering bush to hide. Guards investigate your last known position when they lose sight of you. Theft raises the alarm immediately. At ranks 3 and 5 another officer joins the search.

## Project and export

Open `project.godot` and run the main scene. The village and interface are built at runtime. See `scripts/island.gd` for the shore, dock, water and meadow, `scripts/town.gd` for seeded placements and navigation, `scripts/actor.gd` for animation and gravity, `scripts/game.gd` for controls and patrols, and `scripts/hud.gd` for the overlay.

Install the standard Godot 4.7.2 editor and its matching export templates through **Editor → Manage Export Templates**. Run the commands below from the folder containing `project.godot`. The repository includes the prepared assets and the `Web` export preset.

### Windows

With Godot on PATH, run `.\build-web.ps1`. To select an editor explicitly, pass `-Godot` with the path to its console executable. The default outputs are `../web/index.html` and `../Goblins-Take-All-web.zip`. Use `-OutputRoot` to choose a different destination.

### Linux

**Build for the browser.** The commands assume the Godot editor executable is named `godot` on your PATH. Substitute `godot4` or the path to your editor if needed.

```sh
mkdir -p ../web
godot --headless --import
godot --headless --export-release Web ../web/index.html
cp THIRD_PARTY.md ../web/
```

Serve the build locally with Python 3, then open [Goblins Take All](http://127.0.0.1:8065/). Press Ctrl+C to stop the server.

```sh
python3 -m http.server 8065 --bind 127.0.0.1 --directory ../web
```

To package the browser build with its credits, run the following command with `zip` installed.

```sh
(cd ../web && zip -q ../Goblins-Take-All-web.zip index.* THIRD_PARTY.md)
```

**Optional Linux desktop build.** To play directly from the source folder, run `godot --path .`. For a standalone x86-64 build, first open **Project → Export → Add…** in the editor, select Linux and name the preset `Linux`. Keep the executable and any generated `.pck` file together. See [Godot’s export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html) for preset options.

```sh
mkdir -p ../linux
godot --headless --import
godot --headless --export-release Linux ../linux/Goblins-Take-All.x86_64
cp THIRD_PARTY.md ../linux/
chmod +x ../linux/Goblins-Take-All.x86_64
../linux/Goblins-Take-All.x86_64
```

## Art and shader credits

Each character has a folder in `art/characters/`. Each environment model has a folder in `art/environment/` with its geometry and any textures it uses alone. Models that share textures reference `art/environment/shared_textures/`. Icons and character portraits are in `ui/`. Keep Godot import settings and UID files in version control. Godot regenerates its ignored `.godot/` cache on first import.

- **Character models by Vault Models** from `vault-models-npcs`, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The models have been modified with skeletons and four-weight skinning. See the [model list and adaptation notes](THIRD_PARTY.md#character-models).
- **Quaternius** released the Universal Animation Library 1 Standard and the Standard editions of the Medieval Village, Fantasy Props and Stylized Nature MegaKits under [CC0 1.0 Universal (CC0 1.0)](https://creativecommons.org/publicdomain/zero/1.0/). The library supplies character motion and the kits supply village props, buildings and vegetation. The game generates the dock, boat, grass tufts, island and street paving at runtime.
- The CC0 [Anime Style Sky Shader](https://godotshaders.com/shader/anime-style-sky-shader/) by ProfesorShader was adapted for small layered clouds and a blue gradient.
- The CC0 [Stylized Customable Grass](https://godotshaders.com/shader/stylized-customable-grass/) by Calico was adapted for batched mesh tufts with gusts and local flattening.
- The CC0 [Absorption Based Stylized Water](https://godotshaders.com/shader/absorption-based-stylized-water/) by Malido was adapted for Compatibility depth coordinates, shallow-water refraction, shoreline foam, Fresnel shading and waves. It skips the screen-space reflection pass. All three adaptations share one seamless noise texture.
- The campfire reuses that texture on two upright quads for the flame and smoke. The stones, coals and logs share a single mesh. See [third-party notices](THIRD_PARTY.md) for the two MIT shader credits and license.

