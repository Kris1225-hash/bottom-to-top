# Tin Can Motors in Unreal

This optional Unreal Engine 5.9 lighting studio imports the same baked models that ship in Hard Shoulder FM. You can edit the map, pilot its camera, move individual wheels, change finishes and relight the forecourt. The drive, simulation, save system and shipped renderer all run in the Swift and Metal app.

## Make a level

On an Apple silicon Mac with Unreal Engine 5.9, Xcode and its Metal toolchain already installed, run the following commands from the game checkout.

```sh
python3 -B Tools/Unreal/run.py --save
python3 -B Tools/Unreal/run.py --reopen
```

The script looks in the shared Epic Games installation. For a custom location, set `UE_ENGINE_DIR` to the **Engine** folder within UE_5.9. The Metal compiler must respond to `xcrun --no-cache --sdk macosx metal -v` and the equivalent call for `iphoneos` with your selected Xcode. The filesystem cache path must fit within 119 characters. Use a shallow checkout if you hit this limit.

Each save makes a new `Build/UE/<date-time>/TinCan.uproject`. Open that file in Unreal and pilot **HSFM_Camera**. The startup level is **/Game/TinCan**. The launcher runs a separate unattended offscreen editor, with its own user directory and a project-local shader cache. A warm cache on APFS can be cloned into the next project. Keep a copy of **Content**, **Exchange**, **Config** and the project file if you clear Build. Back up any edits first.

The second command opens the most recent saved level in another process and checks its actor labels, first material slots and the camera. Close any interactive copy of that project before testing it. Both runs leave screenshots, GPU pass metadata, a small result file and diagnostic logs under **Runs**. The full diagnostics can contain local paths. Keep them private. With neither flag the launcher makes a transient test in `Build/HardShoulder/UELab`. The overall timeout defaults to 1,800 seconds. An additional 900-second watchdog covers the editor script.

## Edit the layout

[scene.json](scene.json) specifies the pack, model, detail level, optional paint colour, placement in centimetres and yaw in degrees. [exchange.py](exchange.py) reads BTM2 batches and writes one glTF binary per part, retaining local wheel pivots and converting paint channels to PBR colours. [forecourt.py](forecourt.py) places the imported meshes, a sign, three lights, camera and primitives. To inspect just the exchange files, run `python3 -B Tools/Unreal/exchange.py`. The exporter needs only Python's standard library and the baked packs in this repository. It writes to `Build/HardShoulder/UELab/Exchange` by default.

Unreal assets and caches stay local. The [original Blender sources and mesh recipes](../../art/WORKSHOP.md) feed the game. Unreal material or level edits do not automatically propagate back. The [recorded test](../../Reports/unreal/README.md) shows which effects ran on the development Mac.
