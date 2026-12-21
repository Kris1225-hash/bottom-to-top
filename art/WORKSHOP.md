# Blender workshop

The editable scenes in **art/Studio** use one Blender collection per model and distance level. In the Outliner, hide the other collections to isolate one. Select the empty for an axle, limb or ramp to rotate its whole assembly. Every model in the studio shares the same metre scale. The collection racks only position the models for editing. The exporter drops the rack transforms.

## Offline source copy

**Play/Hard Shoulder FM - Source.zip** includes the committed game source, models, reports and editable studios. Open an existing file such as **art/Studio/motors.blend** directly in Blender. Use a copy for edits. No add-on or sign-in is required. The normal game build can use the baked geometry without opening Blender.

The archive includes the source revision in **Reference/Revision.txt** and an earlier game snapshot in **Reference/Original.tar**. The comparison tool extracts that snapshot into a new build folder. These commands work from the unzipped source folder on an Apple silicon Mac with developer tools, Python 3 and Metal ray tracing.

```sh
shasum -a 256 -c SHA256SUMS
./build.sh
./compare-art.sh Build Build/Review --four
```

Open **Build/Review/highlights** for wet Truro, the ferry, night Milton Keynes and the A9. The four-image run has its own folder so it can sit alongside the full collection. It also renders the Truro terrace and boarding ramp into the temporary folder. The renderer retains some detailed shoreline meshes as the ferry departs. Jumping directly to the offshore shot would change the scene. For all 661 views, omit `--four`.

To make another source snapshot from a Git checkout, commit your changes and run `./package-source.sh`. It includes the local scene matching each committed recipe. Regenerate any missing scene with the command below. The packer checks file contents after unzipping and leaves the new archive under **Build**. To select a different name, pass a fresh output path as its first argument. Your saves, raw test captures, Git history and movies stay out of the archive.

## Regenerate an editable scene

From the project directory, using the installed Blender 5.1 executable and a Metal-capable Mac session, run

~~~sh
./models.sh art/Models/motors.py
./build.sh
./run.sh --lookbook --only cars --quality 3 --out Build/CarTests
~~~

Running ./models.sh with no arguments rebuilds **all** studios and packs with up to three background instances of Blender. The default targets are art/Studio and art/Packs. Save hand-edited projects under a separate filename before regenerating from a recipe. The commands recreate the studio with the recipe's name.

### Full round trip

Run `./check-studios.sh` from the repository root to evaluate every recipe, open each new Blender file in a fresh background process with automatic script execution disabled, and compare the two exports with the game packs. This uses up to three Blender processes at a time. The check writes to a new `Build/StudioCheck-*` directory. It leaves hand-edited studios alone. See the [latest pack-by-pack comparison](../Reports/release/fit/studios.csv), [total model count](../Reports/release/fit/studios.txt) and [close-up checks](../Reports/release/fit/README.md).

The launcher checks for a Metal device before starting Blender. If this preflight fails, keep the existing packs and run the workshop in a logged-in macOS session with GPU access. No administrator prompt is needed. The game and its normal build use the checked-in geometry directly.

## Export an edited .blend

Keep the root and joint empties, mesh parenting and material slots. The vertices, topology, bevel modifiers, materials and joint positions can all be changed in Blender. Each material carries btt_colour, btt_srgb and btt_material properties which the exporter reads. Copy a project material to make a new one. Colour values in btt_srgb are 24-bit integers. A non-fixed btt_colour is a live paint channel that the game controls.

Before replacing anything, export to an inspection folder and read its triangle and bounds report.

~~~sh
PACKS=Build/Inspection ./models.sh art/Studio/motors.blend
cat Build/Inspection/motors.csv
~~~

The exporter reads evaluated meshes, triangulates each polygon, calculates a flat normal and writes geometry relative to the parent joint. Edit geometry in the mesh rather than changing the root scale. Changing an empty's rotation in a saved file changes the bind pose. Return the rig to rest before exporting. To install an edit, name the source with the existing pack's stem, pass its path to ./models.sh without PACKS, then rebuild the game. Backport hand edits into the source recipe or archive the edited studio separately.

## Check the result

* The CSV for each pack reports parts, emitted triangle count, culled degenerate triangles and axis-aligned bounds in game coordinates. One game metre equals one Blender metre. Compare against [the style sheet](STYLE.md).
* Run ./test-art.sh --round-trip to check the studio fixture, .blend reopening, native importer, normals, live paint and malformed pack handling. The importer fixture is independent of production packs. The same test also reads the shipping verges pack, joins the exported triangles and checks that every branch and crown connects to a rooted trunk at all three levels. Run ./test.sh --metal to include assembled production meshes, real Metal rendering and gameplay.
* Each capture group can be selected using --only cars, ship, people, towns, landmarks or studies. Use names from the cameras.csv file to select individual views, separated by commas.
* To compare two runs with matching camera logs, use the following commands. The tool checks time, weather, lens, eye, target and pixel size before placing the two native captures side by side.

~~~sh
swiftc -swift-version 5 Tools/Compare.swift -o Build/Compare
Build/Compare Build/Before Build/CarTests Build/Pairs
./run.sh --bench --tour --quality 3 --frames 540 --out Build/CarTour
python3 Tools/performance.py Reports/art/baseline.csv Build/CarTour/tour.csv
~~~

For a fresh checkout the original camera baseline is revision 95c7d2c. Build it in a separate directory and run its executable with --lookbook --quality 3 and an absolute --out path to the main project's Build/Before directory. Keep the current checkout in place. Timing comparisons require the same eight moving fixtures, pixel dimensions and warm-up policy. Single screenshot times include streaming, pipeline warm-up or acceleration structure creation and should be excluded from performance conclusions.

### Reproduce the matched photographs

Run `./compare-art.sh Build Build/Comparisons` after a build. A temporary folder inside Build contains a copy of the pre-upgrade game from **Reference/Original.tar** or the Git checkout. The script inserts only the additional study camera list into its lookbook and compiles it independently. It runs both games with the Metal RT preset and an isolated profile, then verifies their camera logs before making pairs. The streets folder covers the original lookbook, including wet Truro, the ferry, night Milton Keynes and the A9. The studies folder contains the close views. For a packaged build substitute Play for the first argument.

### Browse the pairs on a Mac

Open **Play/Comparisons/Light table.app**. Keep the **streets** and **studies** folders next to the viewer. It reads each matched JPEG and its camera index directly. Drag the divider or click anywhere in the picture. The Before and After buttons show either version by itself. Split returns the handle to the centre. The folder button reveals the pair in Finder.

![Wet Truro in the viewer](../Reports/release/viewer/main.jpg)

| Key | Action |
| --- | --- |
| 1 through 4 | Show wet Truro, Northline, night Milton Keynes or Kessock Bridge |
| Left or right arrow | Browse the current results |
| Space | Switch between before and after |
| Escape | Centre the split when browsing |
| Command F | Search by vehicle, location, title or camera ID |
| Return | Return from search to the picture |

Use the **Streets** and **Studies** buttons to narrow a search. For example, try `truro`, `midge` or `northline`. The viewer has [a compact layout](../Reports/release/viewer/compact.jpg) and uses the existing pictures without changing the files.

To make a viewer from a fresh checkout, first reproduce the matched photographs as described above. Then run these commands. The second one tests the filters, decodes each pair, checks the original 1920 × 1080 crops and saves two [layout samples](../Reports/release/viewer/tests.txt) without presenting a window.

```sh
./light-table.sh Build/Comparisons
"Build/Comparisons/Light table.app/Contents/MacOS/LightTable" --check --all --proof Build/PreviewTable
```

### Diagnose the GPU work

Run `./ray-cost.sh Build Build/Breakdown bowes 540` to repeat one fixture with both ray types, neither, sunlight only and reflections only. Choose one of lizard, truron, h8n, sheffieldn, bowes, drum, inverness or cairn. The CSV retains the diagnostic label. All passes build the acceleration structures. These deltas are sensitive to caches, GPU clock rates and divergent rays. Use a paired eight-stop tour for reporting performance.
