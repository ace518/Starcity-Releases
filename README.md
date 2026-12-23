# Star City

[Download the full city ZIP](https://github.com/ace518/Starcity-Releases/archive/refs/tags/v0.2.2-city.zip) · [Play the Arcade edition](https://arcade.mybrainonpaper.com/games/star-city) · [Report an issue](https://github.com/ace518/Starcity-Releases/issues/new)

This is the full playable **Godot Community Edition** of Star City, based on v0.2.2. Explore the central spire and gate room, visit the six pier districts, take the lifts, walk the connecting bridge or fly above the harbor.

The Community Edition has its own waterfront, sunken terrace and building layout. It includes 238 tower lots and 31 district venues. Some upper floors are unfurnished shells. Expect differences in the coastline, building positions and views compared with the Arcade edition.

## Play locally

1. Download and extract the ZIP above, or clone this repository.
2. Import [Godot/project.godot](Godot/project.godot) into the standard Godot 4.7.2 editor. Wait for the first asset import to finish.
3. Press **F5** to run [the city](Godot/city.tscn). The initial build can take a while. All required city data is included.

Walk with **WASD** and look with the mouse. Double-tap **Space** for flight. Use **M** to open the map and **G** to guide a walk. **F7** starts or leaves the tour.

To inspect the S-02 security room on its own, open [room_preview.tscn](Godot/room_preview.tscn) and press **F6**. The [earlier room-only snapshot](https://github.com/ace518/Starcity-Releases/tree/v0.2.2-source) remains available.

## Explore the source

| Area | Files |
| --- | --- |
| Starting scene | [City](Godot/city.tscn), [spire integration](Godot/scripts/spire.gd) and [player](Godot/scripts/expedition.gd) |
| Structures | [Building kit](Godot/scripts/kit.gd), [skyline](Godot/scripts/skyline_blocks.gd), [central spire](Godot/scripts/spire_rebuild) |
| Individual designs | [Tower 009](Godot/scripts/core009), [clinic 010](Godot/buildings/shell_010.gd), [security floor](Godot/scripts/spire_floors/S-02.gd) |
| World | [Waterfront](Godot/scripts/waterfront.gd), [layout and routes](Godot/data), [lighting and surfaces](Godot/assets), [shaders](Godot/shaders) |

Godot assembles the city at runtime. The deck, placement data, navigation charts, quay panels and lighting maps are supplied as project assets. The offline authoring tools, private development history, reference artwork, engine binaries and Arcade site are outside this distribution.

After changing collision geometry, regenerate navigation in a working copy with `godot --headless --path Godot --quit-after 12 -- --qa=bake`. Check the log for the navigation chart count. This command does not regenerate the deck or its lighting.

The default game does not enable external quest scripts. Only use `--trusted-quests` with code you have reviewed.

## Export for the web

Install the matching Godot export templates and create the `build/web` folder. With the editor on your PATH as `godot`, run these commands from the repository root.

```sh
godot --headless --path Godot --import
godot --headless --path Godot --export-release Web ../build/web/index.html
python -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

Open http://127.0.0.1:8000/ in your browser. This uses Godot's standard web page.

## Reuse and credits

Original code and documentation use the [MIT License](LICENSE). Original project artwork, sound and design data use [CC BY 4.0](ASSETS.md). See the [credits](Godot/Licenses/credits.txt) and [Godot notices](Godot/Licenses).

Star City is an independent fan project. It has no official affiliation or endorsement. These licenses cover only the contributors' own rights. They grant no rights to third-party characters, fictional settings, designs, trademarks or other protected material.
