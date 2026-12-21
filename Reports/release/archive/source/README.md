# Rebuilding the game without Git history

This report records the earlier offline source copy at `657f4ce`, before the [launch screen change](../../glass/README.md). The 141,006,077-byte archive includes the current source, world data, generated models, tools, editable Blender projects and a snapshot of the original art build. The [workshop guide](../../../../art/WORKSHOP.md#offline-source-copy) has the commands. The release folder also contains later test reports, added after the archive was cut.

## Game

The packer checked all 1,297 entries in **SHA256SUMS** after unpacking. Starting with an empty build directory, I ran `./build.sh` and `./run.sh --check-bundle` in that copy. The [build](build.txt) verified the models, photos and both ghost recordings. Signature verification passed and all 98 files in the app matched **Play/Bottom to Top.app** byte for byte. The [local checksums](../local.sha256) include the executable and both zip files. New builds using different tools may produce other hashes.

The [19 audit tests](audit.txt) passed from the extracted source. Its drive and activity checks reproduced [the four journeys](../verified.txt) and [all 28 activity results](../../missions/verified.txt) from the text records. These offline audits are separate from the playthroughs.

## Blender

Blender 5.1.2 opened all [66 studios](scenes.csv) in background processes with automatic script execution disabled and exported the geometry to scratch files. All 66 mesh files and all 66 geometry reports matched the checked-in packs. The launcher tested the M5 Pro Metal device first. The Blender readback used the first source snapshot at `a603cc7`. The only subsequent changes in the final archive were the comparison script, its workshop instructions and the revision record. I verified all 66 studio hashes against the delivered source archive and the exported mesh hashes against the game bundle.

## Four comparisons

The first short run went straight to the ferry at sea. The full gallery visits the ramp before casting off. The [streamer](../../../../Source/Streaming.swift) retains the more detailed terrain level for a short distance to avoid flicker. Without that approach the earlier scene showed 73,537 triangles instead of 78,556 and the current one showed 159,405 instead of 185,408. The camera coordinates and weather still matched.

The [four-shot command](../../../../compare-art.sh) now renders the nearby terrace and ramp on the way, then selects just the requested pairs. I ran it from the delivered zip. The [image pairs](matched.csv) agreed on position, view, time, weather and resolution. The [native capture log](compare.txt) shows both ferry triangle counts restored. Its timings include the cost of setting up the scenes.

A separate comparison used each of those eight PNGs against its counterpart from the full gallery. All [earlier frames](original.csv) matched pixel for pixel. In the [current frames](current.csv), wet Truro, Northline and the A9 bridge matched exactly. Five pixels out of 2,073,600 in night Milton Keynes differed by a single channel level. After both builds and the comparisons, all 1,297 source hashes still verified.

This edition had 830 delivery files, including both apps, films and the full comparison library. To check the contents of the current Play folder against its own manifest, run this from the original project directory.

```sh
(cd Play && shasum -a 256 -c Checksums.sha256)
```
