# Stillwater · 湖畔の朝

[**湖畔を歩く / Walk around the lake**](https://yo4e.github.io/stillwater/)

[![A sunlit mountain lake seen from the footpath in Stillwater](docs/lake.jpg)](https://yo4e.github.io/stillwater/)

水辺から林を抜け、対岸まで。岸へ近づくとさざ波が大きくなり、浅瀬では足元で水がはねます。最初の岸辺の左手に、湖に向いた木のベンチがあります。座って、林から聞こえる鳥の声を探してみてください。

Follow the footpath around a small alpine lake in this first-person Godot 4.8 scene. A lap takes about a minute. Stop at the water’s edge to see the pebbles below the surface and the trees reflected above them.

## 20MBで、どこまで湖畔にいる気分になれるか

Stillwater は、できるだけ少ないデータで、どこまで本物らしい景色と音を作れるかを探る実験です。

ベンチに座っていると、対岸の木々が揺れ、湖面にさざ波が立ち、少し遅れて、すぐそばで葉の擦れる音がします。ひと吹きの風が湖を渡ってくる様子を、木や水面の動きと音の時間差で表現しています。

**ブラウザで歩ける3D版は、全体で20MB以内を目指します。** 波紋、木漏れ日、鳥の声とベンチを加えながら、ゲーム本体は10.23MBから8.96MBに縮めました。圧縮したGodotエンジン、起動画面、ページと音声処理のファイルを合わせて、現在は **19.40MB**（19,396,105バイト）です。3D版が動かないときに読み込む360度ビューは別に集計します。

*How real can a lakeshore feel in 20 MB? Stillwater explores how much a small 3D scene can convey through the timing of light, motion and sound. The target includes the engine and everything needed for the walk.*

[**風が渡るまで　映像と音の改修記録・新旧比較**](LAKESIDE.md) · [容量の計測方法](tools/check_payload.mjs)

## Controls

| Input | 操作 | Action |
| --- | --- | --- |
| W A S D | 歩く | Walk |
| Shift + W A S D | 早歩き | Walk faster |
| Drag | 見回す | Look around |
| E / 画面のボタン | ベンチに座る・立つ | Sit nearby or stand up |
| Click / Esc | マウスを固定・解除 | Capture or release the pointer |
| Arrow keys | 前進・後退・左右の旋回 | Move forward or back and turn |
| 1 / 2 / 3 | 水辺・林の中・対岸 | Jump to the shore, woodland trail or far bank |
| Q / M / H | 画質・消音・操作案内 | Toggle quality, sound or help |

最初の位置で **E** を押すか「ベンチに座る」を選ぶと、湖の方を向いて座ります。近くから座面や背もたれをクリックしても座れます。ドラッグで見回し、**E** か「立ち上がる」で元の位置に戻れます。

On touchscreens, slide on the left to walk and swipe on the right to look around. Click, tap or press a movement key to start the ambient sound. At the first viewpoint, tap **ベンチに座る** to sit facing the lake. Look around freely and tap **立ち上がる** to return to where you stood.

The live walk uses WebGL 2 and WebAssembly. If it cannot start, **360°ビュー** opens a panorama viewer with three fixed viewpoints. Drag to look around and use the buttons to change locations.

## Inside the scene

- [GDScript](src/main.gd) loads the terrain and vegetation, moves the camera along the ground, and mirrors it beneath the lake to render the reflections.
- The [bench](src/bench.gd) is one mesh built at startup. A [shader](src/bench.gdshader) draws end grain, worn edges, dark iron and brass, and a [small baked shadow](tools/bake_bench.gd) projects the gaps between the boards onto the grass.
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
