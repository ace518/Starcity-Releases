# Star City

This repository shares the Godot code and original assets from Star City v0.2.2. The included example opens the S-02 security room. The full city layout and the data baked from it are omitted. To walk or fly through the full city, use the browser version.

[Play the city](https://arcade.mybrainonpaper.com/games/star-city) · [Download source ZIP](https://github.com/ace518/Starcity-Releases/archive/refs/tags/v0.2.2-source.zip) · [Report an issue](https://github.com/ace518/Starcity-Releases/issues/new)

## Open the example

1. Extract the source ZIP or clone this repository.
2. Use the standard Godot 4.7.2 editor to import [Godot/project.godot](Godot/project.godot).
3. Let the first import finish, then press **F5**. The sample uses a fixed camera. It does not load the city, player controls or navigation.

## Explore the source

| Area | Files |
| --- | --- |
| Security room | [Sample entry](Godot/room_preview.gd), [room geometry](Godot/scripts/spire_rooms.gd), [furniture](Godot/scripts/spire_floors/S-02.gd) |
| Structures | [Building kit](Godot/scripts/kit.gd), [skyline builder](Godot/scripts/skyline_blocks.gd), [spire](Godot/scripts/spire_rebuild) |
| Individual designs | [Tower 009](Godot/scripts/core009) and [clinic 010](Godot/buildings/shell_010.gd) |
| Rendering | [Shaders](Godot/shaders) and [surface assets](Godot/assets) |

The files in the table include both standalone components and modules that depend on world data. The original [city scene](Godot/city.tscn) is included for reading the code. Running it requires your own world data. Use the sample scene as the entry point.

## What is omitted

The city perimeter, terrace, tower and district placements, route charts, relief map, precomputed quays and city shadow map are omitted. The full city scene expects the following project-specific files.

- `Godot/data/waterfront.json`
- `Godot/data/massing.json`
- `Godot/data/wayfinding.json`
- `Godot/data/terrace.json`
- `Godot/data/districts.json`
- `Godot/assets/branch_relief.res`
- `Godot/assets/quays.res`
- `Godot/assets/daylight.res`

Reference images, production plans, private development history, engine binaries, offline authoring tools and the Arcade website are outside this distribution.

## Export the example

Install the matching Godot export templates and create the `build/web` folder. With the editor on your PATH as `godot`, run these commands from the repository root.

```sh
godot --headless --path Godot --import
godot --headless --path Godot --export-release Web ../build/web/index.html
python -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

Open http://127.0.0.1:8000/ in your browser. The export contains the example, with Godot's standard web page.

## Reuse and credits

Original project code and documentation are available under the [MIT License](LICENSE). Original art, authored city data and sound are available under [CC BY 4.0](ASSETS.md). See [the project credits](Godot/Licenses/credits.txt) and [Godot notices](Godot/Licenses).

Star City is an independent fan project. It has no official affiliation or endorsement. These licenses cover only the contributors' own rights. They grant no rights to third-party characters, fictional settings, designs, trademarks or other protected material.
