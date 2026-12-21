# Bottom to Top on Apple M5 Pro

The [current build](glass/README.md) is `f6687b6`. It adds transparent glass to the pilot launch. The main art pass ended at `12c8844`. A [studio test correction](archive/recheck/README.md) in `195821c` left the playable code and resources unchanged. All three ran on the test Mac. Performance data below identifies the build used. The [player guide](../../README.md) explains where to find the sixteen jobs and how to drive, dock, save and restart.

The [current Mac zip drove from the Lizard to Dunnet Head](glass/README.md#the-full-mainland-drive) on Touring and Metal RT. Both runs completed three jobs, escaped a patrol and restarted from a manual save in Leeds. At 1920 × 1080 the mean GPU times were **1.76 ms on Touring** and **4.07 ms on Metal RT**. The [timeline](glass/drive.png) shows intermittent long frames. Compare the [two presets during actual play](glass/performance/road.jpg) or see [all four settings and the cost of the new art](glass/performance/README.md).

The [repeat drives from the preceding zip at 195821c](archive/README.md) reached Dunnet Head on both Touring and Metal RT. Each rendered 125,718 ticks at 1920 × 1080. The input records match the two earlier drives at every one-second sample. The extracted game averaged 1.87 and 4.83 ms of GPU time respectively. Some frames took much longer, particularly during [one pursuit in Truro](archive/README.md#a-pause-during-the-truro-pursuit).

## The offline copy

| Local file | Contents |
| --- | --- |
| Play/Bottom to Top.app | Locally signed arm64 app for macOS 14 and later |
| Play/Bottom to Top - Mac.zip | The app, controls, credits and road book in one folder |
| Play/Bottom to Top - Source.zip | [Offline source](../../art/WORKSHOP.md#offline-source-copy), 66 Blender scenes and an archived copy of the game before the art pass |
| Play/Road book.pdf | Four pages with controls, the route, jobs and crossings |
| Play/Comparisons | [Native split viewer](../../art/WORKSHOP.md#browse-the-pairs-on-a-mac), 36 street scenes, 625 close views and 43 contact sheets |
| Play/Bottom to Top.mp4 | [73-second drive](films/README.md#the-mainland-drive) from the Lizard to the coast book at 60 fps |
| Play/B-side.mp4 | [60-second edit](films/README.md#b-side) with 27 chapter points and an original score |
| Play/Two bells.mp4 and Play/More films | Sheffield bus, thirteen more films and the stereo score on its own |

[Package checks](glass/package.txt) cover all 101 files from the current archive. The package script verifies the Apple code signature, compares the [hashes](glass/files.sha256) before and after packing and runs the extracted app's asset check. The [current package](glass/local.sha256) and the [earlier version](archive/local.sha256) have separate checksums. Both [the current rebuild](glass/source/README.md) and [the previous one](archive/source/README.md) reproduced all 98 files inside their respective apps. The [previous checksums](archive/performance/local.sha256) identify the executable used for the profiles below. These identify this particular local edition. An independent compilation and a new zip can produce different hashes.

The game uses its own Swift and Metal engine. There is no external renderer, service or account requirement. The app looks up its district graphs, models, pictures and shaders inside its bundle. Save slots and photos live outside the game. Test profiles live in separate folders.

## World and artwork

The [atlas check](checks/atlas.txt) counts 44,519 m on the mainland spine and 150,740 m across the entire road graph. Driving north on the mainland streams continuously. The three ferry services enter selected districts with a short fade. The map is an original geographical compression. The northing in an input log measures one coordinate in the game world. It differs from distance travelled along the road.

| Side-by-side view | Look for |
| --- | --- |
| [Wet Truro](../../art/Comparisons/wet-truro.jpg) | Low terraces, coloured doors, slate roofs and street planting |
| [Northline ferry](../../art/Comparisons/ferry.jpg) | Flare above the waterline, anchor pockets, hinged stern ramp and radar |
| [Milton Keynes at night](../../art/Comparisons/night-milton-keynes.jpg) | Roundabout diagram, lit shopfronts and the headlight beams |
| [A9 bridge](../../art/Comparisons/a9-bridge.jpg) | Cable fans, tower crossmembers, the firth and hills beyond the deck |

The [comparison script](../../compare-art.sh) ran the pre-art build at `95c7d2c` with the extra camera list and the new signed app. Both rendered at 1920 × 1080 on Metal RT. All [36 street views](streets.csv) and [625 studies](studies.csv) agree on camera position, target, lens, time and weather. The comparisons span work on lighting, terrain and gameplay as well as the assets. A few subjects were added after the old game was built. Their original views show what stood there before. The [latest comparison](glass/README.md#art-comparison) uses the extracted game with the clear launch screen.

The [workshop](../../art/WORKSHOP.md) explains how to edit the Blender scenes. Reopening and exporting all [66 scenes](fit/studios.csv) reproduced all 221 models at 476 levels of detail, with 287,557 triangles summed across all the levels. The game selects a level for each instance. See the [final coastal repairs](fit/README.md) and [mesh tests](fit/closure-after.txt).

## What was tested

* The [current build passed all 28 activities](glass/activities/README.md). The [original package checks](missions/README.md) cover job choices, retries, awkward saves, ferries, radio, weather and lighting. See the [audit output](missions/verified.txt) and [single batch with the corrected studio tests](archive/activities/README.md).
* All [13 groups](checked.txt) passed, including on the [clean build](archive/recheck/suite.txt) and [after the change to the glass](glass/checks/suite.txt). They include [810 job and save checks](checks/jobs.txt), [82 controller checks](checks/controls.txt), [renderer and pose checks](checks/renderer.txt), and [5,660 traffic checks](checks/junctions.txt).
* The [separate traffic runs](traffic/README.md) finished 96 of 96 seeded journeys. These are simulations without a renderer. The [ferry approach test](checks/ferry-road.txt) covered 108 departures. The [sailing suite](checks/sailing.txt) includes walk-on passengers and saved games on the islands.
* A physical [DualSense](../controls/dualsense.txt) produced readings on both sticks, both triggers and 14 buttons. The player also confirmed it worked. Touchpad click was tested in simulation. Scripted controller runs use the game's input path with generated samples.

## Reading the timings

The [test Mac](hardware.txt) has a 15-core M5 Pro and 24 GiB of unified memory. macOS reported Low Power Mode during the release tests on AC. The operating system settings were left alone. Keep three measurements separate.

* **Window** measures the time between actual Metal drawable presentations. The image can be scaled into the window. Callback frequency and GPU completion rate are different measurements.
* **Road test** uses one render per 60 Hz simulation tick with no display pacing. The driver submits inputs at fixed intervals in game time. The serial timer covers the replay, simulation, rendering commands and wait for each buffer. It excludes PNG encoding and presentation. It includes cold starts.
* **Eight-location tour** uses the same moving fixtures for each build. Each fixture discards 90 warm-up frames and measures 540 more. Road tests and the tour report the command buffer's own GPU timestamps. Elapsed time, main-thread CPU consumption and GPU execution can overlap. Process footprint and Metal allocations can also overlap.

## The Lizard to Dunnet Head

Both runs of the same packaged app at `12c8844` started on foot beside the Lizard pub. The input driver took the tape to Kynance in the red Midge GT, picked up *Borrowed time* in Truro, broke contact with the patrol after 16 seconds and finished the handoff. It crossed Milton Keynes on the V6 and saved in Leeds. A fresh app process read that slot, drove over the A9 bridge, fitted the fuse, tuned the dial and completed *One last signal*. The player signed the coast book on foot.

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

## Cost of the art pass

The original is the archived renderer from `95c7d2c` with the added comparison cameras. The previous build is `6066f14`. The final one is `12c8844`. Each signed app ran the same eight moving fixtures at 1920 × 1080 on Metal RT. The first sequence was original, previous, final. The second ran in reverse order. The test rig used default graphics options with both shadows and reflections. [Aggregate load readings](paired-load.txt) include the power mode before the sequence and after each run.

| Version | Mean GPU time across 8,640 samples | GPU p99 per pass | Mean CPU update and encode | Peak footprint | Peak Metal |
| --- | ---: | ---: | ---: | ---: | ---: |
| Original | 5.118 ms | 12.707 / 13.010 ms | 0.720 ms | 772.8 MiB | 103.3 MiB |
| Previous | 4.662 ms | 10.384 / 9.092 ms | 1.509 ms | 987.7 MiB | 193.8 MiB |
| Final | 4.677 ms | 11.090 / 9.371 ms | 1.289 ms | 991.4 MiB | 193.8 MiB |

The [six tours](paired.csv) put the final mean GPU cost within 0.4% of the previous build. The new content uses more CPU time and memory than the pre-art game. Night in Milton Keynes cost 5.93 ms GPU against 4.19 ms originally, and Kessock Bridge took 4.41 ms against 3.74 ms. The night lighting, traffic, terrain and models also changed between these versions. [Local-space acceleration structures](../art/local-rt.md) reduced costs in several other districts.

See the original comparison [outbound](paired-art1.txt) and [in reverse](paired-art2.txt), plus [the previous build](paired1.txt) and [its reverse pass](paired2.txt). Comparing only against the stored [historical run](paired-historical.txt) would show 83.7% higher average GPU time for the final build's first pass. The original executable itself averaged 5.354 ms on this pass with Low Power Mode on, versus 2.653 ms in the historical run. The repeated measurements show how much conditions can vary.

The [extracted archive](archive/metal.txt) also rendered test frames on both Cruise and Metal RT. These small startup frames are a pipeline check and are excluded from the performance samples.

## All four presets

These [moving tests](tour.txt) each ran for 4,320 measured frames, spanning all eight locations. The [summary file](presets.csv) includes CPU and GPU p99 values, peak geometry, memory and time over budget. The [test environment](tour-load.txt) used the same power mode for every run.

| Key and preset | Resolution | Mean CPU / GPU in ms | GPU p99 in ms | Serial p99 in ms | Over 16.67 ms | Peak footprint / Metal in MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 Cruise | 1280 × 720 | 0.927 / 0.837 | 2.988 | 5.545 | 7 | 395.3 / 78.7 |
| 2 Touring | 1920 × 1080 | 0.772 / 1.856 | 4.676 | 6.258 | 2 | 417.3 / 125.6 |
| 3 Grand tour | 2560 × 1440 | 0.862 / 3.365 | 7.742 | 9.471 | 6 | 517.2 / 184.8 |
| 4 Metal RT | 1920 × 1080 | 1.019 / 4.358 | 8.644 | 10.666 | 6 | 1,017.4 / 191.6 |

## Window presentation

The two opening runs at `12c8844` used a muted 1280 × 720 window, a 1920 × 1080 internal image and a 200 Hz monitor. The game requested 67 Hz to target every third refresh. Each test submitted 1,440 frames. The sample excludes the first 65 and last 18 including the screenshot. Both had 1,356 measured display intervals with zero drops, missing timestamps or reversed timestamps inside the sample.

| Display log | Presented fps | Mean CPU / GPU in ms | Display p50 / p95 / p99 in ms | Longest interval |
| --- | ---: | ---: | ---: | ---: |
| [Touring](window/window-1.txt) | 66.60 | 1.379 / 1.684 | 15 / 20 / 25 | 30 ms |
| [Metal RT](window/window-3.txt) | 66.55 | 1.669 / 2.863 | 15 / 20 / 20 | 35 ms |

[Recounting the presentation intervals](window/measurements.csv) from the raw [Touring](window/display-1.csv) and [Metal RT](window/display-3.csv) timestamps matches the app's averages. At 200 Hz each refresh takes 5 ms. For Touring, 396 intervals lasted 10 ms and 381 lasted 20 ms. Only 540 were the target 15 ms. A good mean rate can still include jitter. These brief measurements cover the opening on foot and the run towards Kynance. The full northbound tests above measure offscreen work.

The [separate presentation experiment](window/experiments/README.md) tried timed and minimum-duration display calls. Most buffers in all four short follow-up runs, including their control, returned a presented time of zero. These trials were inconclusive. The release build keeps its original presentation calls.

## Hardware rays

The first engine checkpoint produced [an M5 Pro probe](../../Evidence/metal-proof.txt) with secondary rays switched on and off. In the signed build at `12c8844`, the [gallery test](missions/gallery.txt) confirmed render-stage ray tracing and an active ray pipeline. For the sun test, switching triangle visibility changed 97,376 pixels. The [headlight test](missions/headlamps.txt) isolated the left and right sources, and the [streetlights](missions/streetlights.txt) cast shadows from street level and overhead. Both lamp tests left the daytime control unchanged.

![Left column without reflection rays, right column with them](rays.jpg)

These pairs hold the camera and scene still. Both columns cast shadow rays. Turning on closest-hit reflections changed **310,826 pixels** around Northline and **368,667 pixels** in wet Truro by more than 8 levels in at least one RGB channel. The small controller notice is part of the preceding simulated disconnect check in the same QA session. Both 1920 × 1080 images carry it in the same place. [Rerunning the gallery after unpacking the subsequent build](archive/recheck/gallery.txt) gave the same two counts.
