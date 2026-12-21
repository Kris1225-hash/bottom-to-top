# Through the windscreen

![Looking forward at the Lizard from the pilot boat](lizard.jpg)

## What changed

The earlier build used an opaque window on the pilot boat. The two tests in the [previous release](../../archive/activities/README.md) showed different speckles at the bottom of the glass. Both crops below are 1,030 × 178 pixels taken from *18-through* at the same position, facing the same light.

**Earlier reflection**

![Opaque screen with an unstable dark band at the foot of the glass](before.png)

**Clear pane**

![The bow and foredeck seen through the windscreen](after.png)

The opaque shader began a reflected ray about 18 mm off the surface and ignored hits in the first 9 mm. That was enough to skip the top of the console. A diagnostic pass coloured hits by material, distance and triangle. The strip was visible in this pass. Reducing the offset in a separate test copy removed it.

[The renderer](../../../../Source/Landings.swift) now separates the pane from the solid model as the boat comes into range. Sunlight and the driver's view pass through the sheet. It stays out of the acceleration structure so that a [reflection ray](../../../../Shaders/World.metal) can start directly on the pane without hitting the same triangle. Car glass, opaque materials and the Blender meshes keep their previous behaviour.

## Replays at 1920 × 1080 on the M5 Pro

* The [first](pilot-rt.txt) and [second](pilot-repeat.txt) Metal RT runs each took 14,279 input ticks from Penryn to the arch and back. They loaded a save at sea, made two passes under the arch, moored and walked off. All [39 matching frames](pilot.csv) agreed on every pixel, including both views that varied previously. [Touring](pilot-touring.txt) completed the same trip.
* In the [night crossing to Tresco](soundings-rt.txt) and its [repeat](soundings-repeat.txt), both first-person views matched exactly. Across [all 49 pairs](soundings.csv), five pixels differed by one level in one or more channels. Each run finished the signal job with two reloads and paid £2,080.

These short tests draw every twelfth simulation step plus the named captures. The [assembly test](../../../../Tests/IslandArt.swift) also checks that the pane follows the console at three berths, three tiller positions and three detail levels. Distant boats omit the sheet.

To repeat the image check, run these commands after building. Use fresh output directories.

```sh
./run.sh --pilot --quality 3 --out Build/First
./run.sh --pilot --quality 3 --out Build/Second
swiftc -O Tools/FrameDiff.swift -o Build/FrameDiff
Build/FrameDiff --captures Build/First Build/Second
```

To repeat the Scilly trip, replace `--pilot` with `--soundings --night` in both calls. The logs here were captured while another compilation ran. Use the dedicated road tests for timing comparisons.

## Checks with spray at every step

The quick replay and the full replay draw the same boat. They produce different wakes. [RoadSpray](../../../../Source/RoadSpray.swift) clears old particles if more than eight ticks pass without a draw, so the sparse test never accumulates the full bow spray. I compared two additional runs using `--every` against the packaged activity tests at the same cadence.

* [Penryn](pilot-full.txt) drew all 14,279 simulation steps. [38 of 39 pictures](pilot-full.csv) matched exactly, including *17-centre* and *18-through*. Ten pixels varied in *28-channel* by at most four levels per channel.
* [Tresco](soundings-full.txt) drew all 13,503 steps. [47 of 49 pictures](soundings-full.csv) matched exactly, including both helm views. Four pixels in *06-cast* and *07-breakwater* changed by one level.

Both repeats shared GPU time with other tests. The separate drive and touring tests measure the frame costs. For the edited video of the run through the arch, see [Through the window](../../films/README.md#through-the-window).
