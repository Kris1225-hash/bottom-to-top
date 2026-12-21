# Road test of the unzipped Mac game at 195821c

These records identify the package before the [launch glass update](../glass/README.md). The checksums below belong to this earlier package.

The [archive and local app](local.sha256) both contain the signed executable from the [clean build](recheck/README.md) of `195821c`. The previous release measurements used `12c8844`. Only the station-order test changed in the game source. The [file comparison](checks.txt) covers the app resources, credits, guide and executable after extraction.

I ran two scripted journeys with the copy inside **unpacked/Bottom to Top**. Each started on foot at the Lizard, collected a car, completed *Dead air* and *Borrowed time*, evaded a patrol, crossed Milton Keynes on the V6 and saved at Leeds. The first process quit. A second process read that save and drove to the Highland crossing, Inverness and the north coast. The courier delivered *One last signal* and signed the coast book on foot.

The [independent replay audit](verified.txt) compares those drives with the two [earlier runs](../README.md#the-lizard-to-dunnet-head). All four used the same inputs and produced identical results in 2,096 samples of motion, weather, vehicle, condition, job state and pursuit. Every drive covered 27.70 game miles and included 131 metres on foot. There were no contacts and no frames missing the centre terrain tile. The two one-second samples on either side of the relaunch were 0.93 metres apart.

All [40 labelled route images](drive-frames.csv) were byte-identical between releases at the same preset. The [image comparison](../../../Tools/FrameDiff.swift) also decoded the PNGs and compared all 82,944,000 pixel pairs. Run it with `--captures` for two folders from the same scripted drive. Use the separate trace check first to establish that both runs reached the same places.

A [separate run of 28 activities](activities/README.md) tested the same signed app and compared all 683 labelled captures with the previous runs.

## Reading the numbers

These are 1920 × 1080 offscreen timings on the M5 Pro. The game submitted and waited for a command buffer on each of the 125,718 fixed steps per trip. The simulation rate is 60 Hz. The test runs as fast as the Mac can complete each step. Display pacing is measured separately in the [window tests](../README.md#window-presentation).

CPU elapsed covers simulation and rendering commands, including streaming. Thread time counts CPU consumed by the replay thread, including submission and completion. GPU time comes from Metal. Serial elapsed includes the wait for Metal and excludes writing images. These clocks overlap. The process footprint and Metal allocation can also overlap, so do not add them.

| Route and log | Steps | Mean elapsed CPU / GPU, ms | Mean thread, ms | Serial p99 / max, ms | Over 16.67 ms after 90 | Peak footprint / Metal, MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Touring to Leeds](touring/drive-save.txt) | 53,965 | 0.914 / 2.110 | 0.843 | 7.541 / 156.810 | 72 | 420.5 / 123.7 |
| [Touring to Dunnet](touring/drive-resume.txt) | 71,753 | 0.736 / 1.684 | 0.729 | 5.665 / 94.525 | 17 | 418.0 / 139.6 |
| [Metal RT to Leeds](rt/drive-save.txt) | 53,965 | 1.344 / 5.674 | 1.208 | 14.651 / 455.659 | 237 | 973.8 / 187.5 |
| [Metal RT to Dunnet](rt/drive-resume.txt) | 71,753 | 0.936 / 4.198 | 0.906 | 10.197 / 99.816 | 33 | 1,007.9 / 209.6 |

Weighted by the number of frames, the mean CPU elapsed / GPU times were **0.81 / 1.87 ms** on Touring and **1.11 / 4.83 ms** on Metal RT. Peak process footprints were 420.5 and 1,007.9 MiB respectively. Process and Metal memory were sampled once a second. The terminal logs give timings for every tick in aggregate. The [checker](../../../Tools/CheckDrive.py) independently associates each memory sample with a position and verifies the memory peaks.

![Timings over both drives in the extracted game](drive.png)

The upper series uses the median of the GPU samples in each [15-second interval](intervals.csv). The lower series counts all long serial frames after each process's first 90 frames. Of the 125,538 steps left in each drive, 89 Touring and 270 Metal RT frames took more than 16.67 ms. This includes 14 Touring and 40 Metal RT frames longer than 50 ms.

The [longest Touring frame](touring/slow.csv) took 156.81 ms near the stones. The actor update occupied 93.71 ms of that interval but used 0.98 ms of CPU. The GPU recorded 2.14 ms for that frame. Among all the long warm frames, 87 of 89 on Touring and 261 of 270 on RT had neither pending tile builds nor uploads. On three Touring and nine RT frames, GPU execution itself exceeded 16.67 ms. None of the long frames after warm-up used more than 16.67 ms of CPU on the main thread.

### A pause during the Truro pursuit

At step 7,946 on Metal RT the [frame record](rt/slow.csv) shows **455.66 ms elapsed**, of which **454.00 ms** passed between submitting the command buffer and returning from the completion wait. Metal recorded 4.00 ms of GPU execution and the replay thread used 1.21 ms of CPU. There were no uploads or pending terrain builds. The earlier RT trip completed that same tick in under 8.34 ms.

The [pursuit data](pursuit.csv) uses ticks 7,429–8,440 inclusive for all four drives, corresponding to the ledger alarm through the escape at the precision of the log. The [recorder](../../../Source/FrameProbe.swift) keeps one row every 120 frames plus every frame at or above 8.33 ms. Frames omitted from this extract fall below that threshold. The peak and counts above 16.67 ms use all the slow frames.

| Game source | Quality | Above 16.67 ms | Above 100 ms | Longest, ms |
| --- | --- | ---: | ---: | ---: |
| `12c8844` | Touring | 1 | 0 | 62.14 |
| `12c8844` | Metal RT | 0 | 0 | 12.06 |
| `195821c` | Touring | 2 | 0 | 60.42 |
| `195821c` | Metal RT | 62 | 7 | 455.66 |

The wait identifies where the time went. Neither a process scheduling delay nor a particular competing workload can be established from these counters. Both [Touring](touring/power.txt) and [Metal RT](rt/power.txt) ran on AC power with Low Power Mode on. The aggregate system readings at the start, restart and finish include other applications. No power setting was changed.

I [repeated the entire southern leg](rt/repeat/drive-save.txt) with the same extracted executable in a new process and a new test profile. The exact same 900 samples and 11 images came back. The [second pursuit](rt/repeat/pursuit.csv) had three serial frames above 16.67 ms. Its longest was 36.75 ms. Frame 7,946 took under 8.34 ms. Across the full 53,965 steps, [63 warm frames](rt/repeat/slow.csv) exceeded 16.67 ms and the longest warm frame took 97.46 ms. [Power and load readings](rt/repeat/power.txt) were taken at both ends. The shorter repeat timings do not rule out stalls in future sessions.

## Check these results

From the project directory, these commands read the captured data. The third command regenerates the chart with an installed copy of `rsvg-convert`.

```sh
python3 -B Tools/CheckDrive.py Reports/release/touring Reports/release/rt Reports/release/archive/touring Reports/release/archive/rt
python3 -B Tests/ReleaseChecks.py
python3 -B Tools/RoadChart.py --folder Reports/release/archive
```

For a new drive, see [Reproduce the checks](../../../README.md#reproduce-the-checks). Use the path to the unpacked executable in place of the one under **Build**. Use new output folders for the individual presets and keep the same output folder across the two legs of each drive.
