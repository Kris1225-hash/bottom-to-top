# The clear windscreen build

The signed Mac game uses the Swift and Metal sources at `f6687b6`. This revision changes the pilot boat glass. It keeps the driving code, jobs and all Blender assets from the [preceding release](../archive/README.md). The [101-file check](package.txt) covered the extracted app, guide, credits and controls. All [101 checksums](files.sha256) also passed in the staged Play folder. The extracted executable [rendered on Cruise and Metal RT](metal.txt).

The [offline source rebuild](source/README.md) matched the complete application, including the signature. Its 66 Blender scenes and the [16 films and score](../films/README.md) are included in the local delivery. The source zip contains the scenes and recording tools. The films live in **Play**.

The [M5 Pro performance report](performance/README.md) compares the original, previous and current art in both run orders. On Metal RT at 1920 × 1080 the current build used **4.04 ms of GPU time** per frame across eight moving scenes, against **4.06 ms** before the art pass. Memory and CPU costs increased. The [preset table](performance/README.md#all-four-presets-on-the-current-build) includes the slow frames.

Both [complete drives](#the-full-mainland-drive) reached Dunnet Head. The current package averaged 1.76 ms of GPU time on Touring and 4.07 ms on Metal RT along the full route. The shorter eight-scene benchmark above uses a different mix of locations and weather.

## What changed at the helm

[The close comparison](launch/README.md) shows the fault at the foot of the windscreen, how the glass draws now and how to repeat both checks. The amount of geometry drawn stayed constant. The two glass triangles no longer occlude reflected light or cast an opaque shadow.

## Tests

All [13 test groups](checks/suite.txt) passed. These include [810 job and save checks](checks/jobs.txt), [82 controller checks](checks/controls.txt), [ferry boarding](checks/sailing.txt), [junctions](checks/junctions.txt), [the continuous route simulation](checks/trip.txt) and [27 checks of the glass position](checks/renderer.txt). The [atlas](checks/atlas.txt) measures 44,519 metres on the spine, 150,740 metres of roads in total and 54 detours.

The [28 packaged activity tests](activities/README.md) also passed on the extracted game. They covered 683 labelled views and two separate street lighting masks. The [twelve changes selected for review](activities/helm.jpg) all show the pilot boat. The [offshore replays](launch/README.md#checks-with-spray-at-every-step) matched all four affected first-person views exactly across repeated runs at full cadence.

## The full mainland drive

Both runs used the signed executable extracted from the Mac zip, a clean test profile and the normal 60 Hz simulation. Automated controls started on foot by the pub, picked up *Dead air* and drove the red Midge GT to Kynance. The driver left the car for the delivery, took *Borrowed time* in Truro, escaped a patrol in 16 seconds and returned the ledgers. The route followed the V6 through Milton Keynes and continued north through Sheffield to Leeds.

Each game saved manually at Leeds, closed and restarted in a new process. The driver crossed the Pennines, took the A9 across the firth and completed *One last signal*. They got out to install the fuse and tune the dial, then signed the coast book on foot at Dunnet Head. The manual restart was the only break in mainland travel.

The [independent replay checks](verified.txt) covered **125,718 rendered frames per drive**, about 34 minutes 55 seconds of play at normal speed. Each trip totalled 27.70 in-game miles, including 131 m on foot. Neither drive hit another vehicle or missed a centre terrain tile. The samples on either side of the restart were 0.93 m apart. All 2,096 one-second records of movement, conditions, job and pursuit state matched across the six drives of the three releases.

All [40 screenshots](drive-frames.csv) matched the corresponding PNGs from `195821c` at the same preset, both as files and as 82,944,000 decoded pixel pairs. The following pictures compare the **two presets in the current zip**. Look at the wet shopfront reflections on the Truro road, the illuminated roundabout and the shadows of the cable stays on the bridge. Each picture shows the full game screen scaled down by half.

![Touring on the left and Metal RT on the right at Truro, Milton Keynes and Kessock Bridge](performance/road.jpg)

### Frame times

Each frame used the full 1920 × 1080 render path. Offscreen playback submitted one frame, waited for the result and immediately began the next. CPU elapsed covers simulation, streaming and command encoding. Metal timestamps give GPU time. Serial elapsed includes submission and the wait for completion. It excludes writing screenshots and presenting to a display. The clocks overlap. The two legs contribute to the mean in proportion to their frame counts. Peak memory comes from the largest one-second sample.

| Preset and logs | CPU mean, ms | GPU mean, ms | Serial mean, ms | GPU p99, south / north, ms | Peak process / Metal, MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Touring · [south](touring/drive-save.txt) · [north](touring/drive-resume.txt) | 0.81 | 1.76 | 2.84 | 4.59 / 3.76 | 447.7 / 139.6 |
| Metal RT · [south](rt/drive-save.txt) · [north](rt/drive-resume.txt) | 0.86 | 4.07 | 5.31 | 9.53 / 6.41 | 1002.3 / 209.6 |

![GPU timing and slow frames across the two packaged journeys](drive.png)

The upper trace shows the median of one GPU sample per second in each [15-second interval](intervals.csv). The bars count **all** serial frames over 16.67 ms after excluding the first 90 frames of each process. Each preset therefore has 125,538 measured frames in the lower chart. The frame logs include the two cold starts as well.

| Preset | Serial above 16.67 ms | Above 50 ms | Above 100 ms | No pending tiles or uploads among those above 16.67 ms |
| --- | ---: | ---: | ---: | ---: |
| Touring | 111 (0.088%) | 22 | 7 | 102 of 111 |
| Metal RT | 154 (0.123%) | 23 | 5 | 150 of 154 |

Within those 265 long frames, the GPU itself exceeded 16.67 ms once on Touring and three times on Metal RT. None used more than 16.67 ms of CPU on the replay thread. This CPU counter excludes blocked time and the work of the ten background terrain workers.

### Where the pauses happened

The [Truro pursuit](pursuit.csv) covers steps 7,429 through 8,440, the same range that included a [456 ms pause in the preceding package](../archive/README.md#a-pause-during-the-truro-pursuit). This time no Touring or RT frame exceeded 16.67 ms during that pursuit. The slowest RT frame took 12.94 ms. On both presets the old problem step, 7,946, completed in under 8.34 ms. The [recorder](../../../Source/FrameProbe.swift) keeps one sample every 120 frames plus every frame taking at least 1/120 of a second. Omitted steps are faster than that threshold.

The longest warm [Touring frame](touring/slow.csv) came in the Southern Uplands at step 17,591 after Leeds. It took **173.69 ms**. The completion wait occupied 120.34 ms and the actor update took 48.57 ms of elapsed time. Metal reported 2.90 ms of GPU execution and the replay thread used 1.79 ms of CPU for the whole step. No terrain uploads or builds were pending on that frame.

I copied the Leeds test save into a fresh profile and [repeated all 71,753 frames](touring/repeat/drive-resume.txt) from there on Touring. The [1,196 route samples](touring/repeat/trace-resume.csv) and [nine PNGs](touring/repeat/frames.csv) matched exactly. In the 30 seconds around the border from step 16,201 to 18,000 inclusive, the number of frames above 16.67 ms fell from 38 to 16. Frame 17,591 itself took less than 8.34 ms on the repeat.

There were still **119** slow frames after warm-up on the repeat, compared with 102 on the first northern leg. [No individual step exceeded 16.67 ms on both runs](touring/repeat/long-frames.csv). The [largest pause on the repeat](touring/repeat/slow.csv) was 335.24 ms on approach to Inverness at step 47,087. The HUD phase accounted for 218.61 ms of elapsed time, including just 0.48 ms of work on the replay thread. The entire step took 1.82 ms on the replay thread and 4.72 ms on the GPU. This pause remains unexplained. The repeat used the [same power mode](touring/repeat/power.txt) and is excluded from the two full-drive means.

The longest warm [Metal RT frame](rt/slow.csv) lasted **183.36 ms** on the north coast, just before the last job. At step 61,087 after Leeds the actor update accounted for 135.18 ms elapsed, of which 0.85 ms was CPU work on the replay thread. Across the entire frame the thread used 2.08 ms and GPU work took 11.61 ms. There were no terrain uploads or pending builds.

The [Touring](touring/power.txt) and [Metal RT](rt/power.txt) system readings include other applications. These measurements show where elapsed time accumulated. They do not establish the cause of system or driver waits. See [the earlier window measurements](../README.md#window-presentation) for actual presentation intervals. The offscreen results cannot guarantee a locked display rate.

### Check the saved evidence

Run these from the project root. The chart command uses `rsvg-convert`. To repeat the actual drive, follow the [replay instructions](../../../README.md#reproduce-the-checks), using the path to the extracted app and a fresh output folder per preset.

```sh
python3 -B Tools/CheckDrive.py Reports/release/touring Reports/release/rt Reports/release/archive/touring Reports/release/archive/rt Reports/release/glass/touring Reports/release/glass/rt
python3 -B Tools/CheckStops.py --audit Reports/release/glass/activities --original
python3 -B Tools/RoadChart.py --folder Reports/release/glass
```

## Art comparison

![The comparison viewer open on wet Truro](viewer.jpg)

The Mac app extracted from the zip supplied all 661 new views. The cameras matched the earlier, pre-art capture at `95c7d2c` on eye, target, lens, time, rain and resolution. The [36 street records](../streets.csv) and [625 studies](../studies.csv) kept the same labels. The [native viewer check](viewer.txt) indexed the new images, opened and split the four favourites, tested search and ran both window sizes.

I also compared the new PNGs with the last version **after** the model upgrade, to isolate this glass fix.

* In [36 street views](streets.csv), 34 matched on every pixel. Five pixels changed by one level in night Milton Keynes. The ramp changed at 22 pixels with a maximum difference of six. Wet Truro, the ferry at sea and the A9 bridge matched exactly.
* In [625 studies](studies.csv), 604 matched on every pixel. The two frames flagged for review show the boat [from the bow](launch/pilot-bow.jpg) and [from the stern](launch/pilot-motor.jpg). In both cases the wheel, console and scenery are now visible through the glass. The pane is also visible in more distant harbour shots.

For a closer look at the first four pairs, open **Play/Comparisons/Light table.app**. Use keys **1** to **4** and drag the divider.
