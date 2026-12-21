# Bottom to Top on Apple M5 Pro

The game code and models in the local **Play** folder correspond to commit `12c8844`. Later commits add test records, packaging, documentation and film tools. The [player guide](../../README.md) explains where to find the sixteen jobs and how to drive, dock, save and restart.

## The offline copy

| Local file | Contents |
| --- | --- |
| Play/Bottom to Top.app | Locally signed arm64 app for macOS 14 and later |
| Play/Bottom to Top - Mac.zip | The app, controls, credits and road book in one folder |
| Play/Road book.pdf | Four pages with controls, the route, jobs and crossings |
| Play/Comparisons | 36 street scenes, 625 close views and 43 contact sheets |

[Package checks](archive/checks.txt) cover all 101 files from the extracted archive. The package script verifies the Apple code signature, compares the [hashes](archive/files.sha256) before and after packing and runs the extracted app's asset check. The app, archive and PDF have [separate checksums](archive/local.sha256). These identify this particular local edition. An independent compilation and a new zip can produce different hashes.

The game uses its own Swift and Metal engine. There is no external renderer, service or account requirement. The app looks up its district graphs, models, pictures and shaders inside its bundle. Save slots and photos live outside the game. Test profiles live in separate folders.

## World and artwork

The [atlas check](checks/atlas.txt) counts 44,519 m on the mainland spine and 150,740 m across the entire road graph. Driving north on the mainland streams continuously. The three ferry services enter selected districts with a short fade. The map is an original geographical compression. The northing in an input log measures one coordinate in the game world. It differs from distance travelled along the road.

| Side-by-side view | Look for |
| --- | --- |
| [Wet Truro](../../art/Comparisons/wet-truro.jpg) | Low terraces, coloured doors, slate roofs and street planting |
| [Northline ferry](../../art/Comparisons/ferry.jpg) | Flare above the waterline, anchor pockets, hinged stern ramp and radar |
| [Milton Keynes at night](../../art/Comparisons/night-milton-keynes.jpg) | Roundabout diagram, lit shopfronts and the headlight beams |
| [A9 bridge](../../art/Comparisons/a9-bridge.jpg) | Cable fans, tower crossmembers, the firth and hills beyond the deck |

The [comparison script](../../compare-art.sh) ran the pre-art build at `95c7d2c` with the extra camera list and the new signed app. Both rendered at 1920 × 1080 on Metal RT. All [36 street views](streets.csv) and [625 studies](studies.csv) agree on camera position, target, lens, time and weather. The comparisons span work on lighting, terrain and gameplay as well as the assets. A few subjects were added after the old game was built. Their original views show what stood there before.

The [workshop](../../art/WORKSHOP.md) explains how to edit the Blender scenes. Reopening and exporting all [66 scenes](fit/studios.csv) reproduced all 221 models at 476 levels of detail, with 287,557 triangles summed across all the levels. The game selects a level for each instance. See the [final coastal repairs](fit/README.md) and [mesh tests](fit/closure-after.txt).

## What was tested

* All [13 groups](checked.txt) passed. They include [810 job and save checks](checks/jobs.txt), [82 controller checks](checks/controls.txt), [renderer and pose checks](checks/renderer.txt), and [5,660 traffic checks](checks/junctions.txt).
* The [separate traffic runs](traffic/README.md) finished 96 of 96 seeded journeys. These are simulations without a renderer. The [ferry approach test](checks/ferry-road.txt) covered 108 departures. The [sailing suite](checks/sailing.txt) includes walk-on passengers and saved games on the islands.
* A physical [DualSense](../controls/dualsense.txt) produced readings on both sticks, both triggers and 14 buttons. The player also confirmed it worked. Touchpad click was tested in simulation. Scripted controller runs use the game's input path with generated samples.

## Reading the timings

The [test Mac](hardware.txt) has a 15-core M5 Pro and 24 GiB of unified memory. macOS reported Low Power Mode during the release tests on AC. The operating system settings were left alone. Keep three measurements separate.

* **Window** measures the time between actual Metal drawable presentations. The image can be scaled into the window. Callback frequency and GPU completion rate are different measurements.
* **Road test** uses one render per 60 Hz simulation tick with no display pacing. The driver submits inputs at fixed intervals in game time. The serial timer covers the replay, simulation, rendering commands and wait for each buffer. It excludes PNG encoding and presentation. It includes cold starts.
* **Eight-location tour** uses the same moving fixtures for each build. Each fixture discards 90 warm-up frames and measures 540 more. Road tests and the tour report the command buffer's own GPU timestamps. Elapsed time, main-thread CPU consumption and GPU execution can overlap. Process footprint and Metal allocations can also overlap.

## The Lizard to Dunnet Head

Both runs of the same packaged app started on foot beside the Lizard pub. The input driver took the tape to Kynance in the red Midge GT, picked up *Borrowed time* in Truro, broke contact with the patrol after 16 seconds and finished the handoff. It crossed Milton Keynes on the V6 and saved in Leeds. A fresh app process read that slot, drove over the A9 bridge, fitted the fuse, tuned the dial and completed *One last signal*. The player signed the coast book on foot.

![Twenty frames from the RT run, in driving order](journey.jpg)

Each preset rendered 125,718 frames in 34 minutes 55 seconds of simulation time. Each covered 27.70 miles with 131 m on foot, zero contacts and zero missing centre tiles. Across the two presets, all 2,096 one-second samples matched, including velocity, vehicle, job, pursuit, condition and weather. The [independent check](verified.txt) also verifies sample spacing, the order of the milestones and a 0.93 m gap between the last sampled position before saving and the first one after restarting.

| Log | Frames | Mean CPU / GPU in ms | Serial p99 in ms | Above 16.67 ms after 90 | Peak footprint / Metal in MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Touring to Leeds](touring/drive-save.txt) | 53,965 | 0.981 / 1.784 | 6.760 | 69 | 427.3 / 123.7 |
| [Touring to Dunnet](touring/drive-resume.txt) | 71,753 | 1.196 / 1.588 | 10.307 | 357 | 415.3 / 139.6 |
| [Metal RT to Leeds](rt/drive-save.txt) | 53,965 | 1.154 / 5.501 | 14.656 | 224 | 973.2 / 187.5 |
| [Metal RT to Dunnet](rt/drive-resume.txt) | 71,753 | 1.039 / 4.399 | 11.799 | 143 | 1,009.0 / 209.6 |

Weighted over both legs, GPU mean was approximately **1.67 ms Touring** and **4.87 ms Metal RT**. The CPU column measures elapsed simulation and command time, which can include waits. Footprint and Metal allocations were sampled once per second.

![GPU time and long serial frames over the journey](drive.png)

The upper graph uses medians of one sample a second. The lower graph counts every serial frame that exceeded 16.67 ms after each leg's first 90 frames. See the [15-second groups](intervals.csv) or regenerate the chart with `python3 Tools/RoadChart.py` and an installed rsvg-convert.

### Stalls and retesting

[Touring](touring/slow.csv) missed 426 times after warm-up and [RT](rt/slow.csv) missed 367 times. The longest Touring frame was in the Highlands during the northern leg. That frame took 487.75 ms elapsed, with 1.2 ms of main-thread CPU consumption, 6.4 ms GPU and neither an upload nor a pending tile build. The actor phase accounted for 439.4 ms elapsed. 394 of the Touring misses and 352 of the RT misses had neither pending builds nor uploads. The counters identify the phase where time passed, but cannot establish what else the system was doing during each stall.

[Readings around the RT trip](rt/power.txt) and [intermediate readings](rt/power-follow.txt) show changes in aggregate Mac load and swap counters. No thermal warning was reported. These are machine-wide totals. The two drives ran at different times, so the raw number of misses cannot isolate the effect of ray tracing. The [earlier executable](first/README.md) also recorded a stall approaching Perth, along with a repeat of that leg.

Run `python3 Tools/CheckDrive.py Reports/release/touring Reports/release/rt` to audit these results without a GPU. For a new pair of tests, follow the [build and replay instructions](../../README.md#reproduce-the-checks).
