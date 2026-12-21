# Rebuilding the local edition

**Play/Bottom to Top - Source.zip** is the offline source at `39449a5`. It includes the game code from `f6687b6`, the 66 editable Blender scenes, the model and district data and a copy of the pre-art game in **Reference/Original.tar**. The local working tree and private repository also contain later test reports. The [workshop guide](../../../../art/WORKSHOP.md#offline-source-copy) describes how to build and edit the game.

1. [Unpacking](source.txt) and checking the 142,197,337-byte source archive verified 1,373 files. The 10,667,355-byte [Mac archive](../package.txt) contains the app, road book, credits and first-drive notes.
2. The [fresh build](build.txt) reproduced every one of the 98 files inside the signed app. [All 19 audit tests](audit.txt) passed without relying on an existing Git checkout. All source hashes still verified after the build and comparison.
3. The [scene checks](../../archive/source/scenes.csv) document the earlier Blender round trip. All 66 editable files in this archive have the same hashes. The [delivery check](ready.txt) also verified the geometry against the new game bundle and the models' triangle reports against the source tree.
4. The [comparison run](compare.txt) built the original executable from its archived source, inserted the current camera list and reproduced [the four pairs](matched.csv). The saved [original](original.csv) and [current](current.csv) images were compared with the complete gallery at 1920 × 1080 before JPEG compression. All 16,588,800 pixel pairs agreed exactly.

In the original project folder the [six delivery checksums](../local.sha256) cover the executable, both archives, road book, Light table and **Play/Checksums.sha256**. The latter covers all 831 files except the manifest itself. To check the installed edition, run

```sh
shasum -a 256 -c Reports/release/glass/local.sha256
(cd Play && shasum -a 256 -c Checksums.sha256)
codesign --verify --strict "Play/Bottom to Top.app"
codesign --verify --strict "Play/Comparisons/Light table.app"
```

These checks describe the specific Mac and build tools used here. Independent signing or a different SDK can produce a different binary.
