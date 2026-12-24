# Stillwater · 湖畔の朝

[**湖畔を歩く / Walk around the lake**](https://yo4e.github.io/stillwater/)

[![A sunlit mountain lake seen from the footpath in Stillwater](docs/lake.jpg)](https://yo4e.github.io/stillwater/)

水辺から林を抜け、対岸まで。岸へ近づくとさざ波が大きくなり、浅瀬では足元で水がはねます。足を止めて、林から聞こえる鳥の声を探してみてください。

Follow the footpath around a small alpine lake in this first-person Godot 4.8 scene. A lap takes about a minute. Stop at the water’s edge to see the pebbles below the surface and the trees reflected above them.

[**風が渡るまで　映像と音の改修記録・新旧比較**](LAKESIDE.md)

最初の岸辺で立ち止まると、風が対岸から水面を渡り、手前の草と葉を揺らします。波紋、木漏れ日、鳥の声を加えて、ゲーム本体は10.23MBから8.94MBになりました。

## Controls

| Input | 操作 | Action |
| --- | --- | --- |
| W A S D | 歩く | Walk |
| Shift + W A S D | 早歩き | Walk faster |
| Drag | 見回す | Look around |
| Click / Esc | マウスを固定・解除 | Capture or release the pointer |
| Arrow keys | 前進・後退・左右の旋回 | Move forward or back and turn |
| 1 / 2 / 3 | 水辺・林の中・対岸 | Jump to the shore, woodland trail or far bank |
| Q / M / H | 画質・消音・操作案内 | Toggle quality, sound or help |

On touchscreens, slide on the left to walk and swipe on the right to look around. Click, tap or press a movement key to start the ambient sound.

The live walk uses WebGL 2 and WebAssembly. If it cannot start, **360°ビュー** opens a panorama viewer with three fixed viewpoints. Drag to look around and use the buttons to change locations.

## Inside the scene

- [GDScript](src/main.gd) loads the terrain and vegetation, moves the camera along the ground, and mirrors it beneath the lake to render the reflections.
- The [water shader](src/ripple.gdshader) combines that reflection with depth, ripples and sunlight. The [foliage shader](src/foliage.gdshader) moves the branches and grass in the wind.
- [Lakeside audio](src/lakeside_audio.gd) follows your distance from the waterline. It chooses between eight dry footfalls and six shallow-water splashes. The distant breeze (48 s), lapping water (33 s) and nearby canopy (11 s) loop independently. Three additional bird calls come from positions in the woods.
- [A moving gust](src/breeze.gd) drives the canopy, drifting seeds, shadows and sound. Each wet footfall starts a wake at the same point and time as the splash. [Visual comparison, size measurements and tests](LAKESIDE.md).
- The new footfalls, lapping water, breeze, rustling leaves and spatial bird calls were generated with OpenAI Sound and edited for the scene. The mix retains bird calls and fine leaf rustle from the original recording. All playable assets are included in [src](src/). [make_sound.py](tools/make_sound.py) is the generator for the original prototype only.
- [Python and C++ tools](tools/) generate the terrain, trees, vegetation textures and sky.

## Run and rebuild

Open [src/project.godot](src/project.godot) in Godot 4.8 and press F6 with the main scene open, or press F5 to run the project.

To serve the prebuilt web version locally, run `python3 -m http.server 8000 --directory docs` from the repository root and open [localhost](http://localhost:8000/).

To rebuild, install the matching Godot Web export templates and Node.js. From the repository root, run the following commands.

```sh
mkdir -p build
godot --headless --path src --import
godot --headless --path src --export-release Web
node package.mjs
```

The Web preset writes its raw export to `build/`. The [packager](package.mjs) compresses the engine and updates the export files in `docs/`. Keep the custom HTML, controls, panorama viewer and imagery there. GitHub Pages serves `main` → `/docs`.

[Godot Engine license and third-party notices](godot-license.txt)
