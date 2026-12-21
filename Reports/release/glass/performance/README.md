# Metal timings in the extracted Mac game

For driving at 1080p, **Touring** gave the most consistent frame times of the two 1080p presets in the [four-preset run](Presets.txt). For wet streets, night driving and the harbour, **Metal RT** adds traced reflections and shadows. The [gallery test](../activities/gallery.txt) measures the effect of switching off reflection rays in two scenes.

These runs used the M5 Pro on AC power with Low Power Mode on. The [system readings](load.txt) include the load of other applications. None of the eight checks reported a thermal warning. No power setting changed during the tests.

See [the same moments on both presets](road.jpg) in Truro, Milton Keynes and at the Kessock crossing. The [full drive](../README.md#the-full-mainland-drive) includes the Leeds restart, memory measurements and a repeat of the longest Touring pause.

## Was the model upgrade expensive?

Across 8,640 measured frames per build, GPU time on Metal RT averaged **4.039 ms** in the current build and **4.061 ms** before the art pass. That small difference falls within the variation between runs. The upgraded game used about 209 MiB more peak process memory and more CPU time. Differences include changes to the engine and world as well as to the artwork.

| 1920 × 1080, Metal RT | Mean CPU, ms | Mean GPU, ms | GPU p99, ms per run | Mean serial, ms | Peak process, MiB | Peak Metal, MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Original · `95c7d2c` with the comparison cameras | 0.529 | 4.061 | 9.55 / 11.13 | 4.882 | 793.8 | 103.3 |
| Previous · `195821c` | 1.148 | 4.065 | 7.29 / 7.90 | 5.744 | 998.0 | 193.8 |
| Launch · `f6687b6` | 0.875 | 4.039 | 7.61 / 7.08 | 5.270 | 1002.9 | 193.8 |

The order was Original, Previous, Launch, then Launch, Previous, Original. The latest game averaged 4.118 and 3.960 ms of GPU time in those two runs. Its [peak triangle counts](paired.csv) rose from 183,405 to 478,374 drawn and from 110,406 to 490,595 in the ray structures. Both later builds reached the same peaks in these scenes. [First comparison](Original1-comparison.txt) · [reversed order](Original2-comparison.txt) · [previous package, first](Previous1-comparison.txt) · [previous package, reversed](Previous2-comparison.txt)

### Where the time went

Each value averages 1,080 GPU measurements at one location across the two runs. The coastal start and Milton Keynes cost more after the upgrade. Pennine rain and Dunnet cliffs cost less. The trip average can hide substantial differences between locations.

| Location | Original, ms | Previous, ms | Launch, ms | Change since original |
| --- | ---: | ---: | ---: | ---: |
| Cornwall coast | 2.236 | 3.349 | 3.630 | +62.3% |
| Wet Truro | 4.447 | 4.696 | 4.477 | +0.7% |
| Milton Keynes at night | 3.380 | 4.895 | 4.596 | +36.0% |
| Sheffield | 3.991 | 4.173 | 3.967 | −0.6% |
| Pennine rain | 6.211 | 4.805 | 4.883 | −21.4% |
| A9 pass | 3.424 | 3.701 | 3.845 | +12.3% |
| Kessock Bridge | 3.577 | 3.818 | 3.662 | +2.4% |
| Dunnet cliffs | 5.224 | 3.080 | 3.251 | −37.8% |

## All four presets on the current build

A separate run used the [same eight moving scenes](presets.csv) at each preset. Each scene had 90 warm-up frames followed by 540 recorded frames. The place and simulation tick agreed for every measured frame across the ten runs, including the paired comparisons above.

| Preset | Internal resolution | Mean CPU, ms | Mean GPU, ms | GPU p99, ms | Serial p99, ms | Serial over 16.67 ms / 4,320 | Peak process, MiB |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Cruise | 1280 × 720 | 1.000 | 0.778 | 2.072 | 5.378 | 5 | 352.9 |
| Touring | 1920 × 1080 | 0.827 | 1.776 | 4.320 | 5.553 | 0 | 411.0 |
| Grand tour | 2560 × 1440 | 0.661 | 3.034 | 6.042 | 6.918 | 0 | 499.9 |
| Metal RT | 1920 × 1080 | 0.964 | 3.946 | 7.534 | 10.171 | 7 | 1002.2 |

The longest serial frame took 8.917 ms on Touring and 142.513 ms on Metal RT. A 60 Hz display interval lasts 16.67 ms. The game updates and encodes commands on the CPU, records GPU execution via Metal command-buffer timestamps, and measures serial time through the completion wait. The clocks overlap. Metal allocations are reported separately from process footprint and should not be added to it. Offscreen runs exclude display presentation. See [window measurements on the earlier build](../../README.md#window-presentation) for actual presentation intervals.

## Repeat the short run

From the project directory with a local Play folder, choose a fresh output directory. The command writes `tour.csv` and `tour.txt`. For Metal RT alone, add `--quality 3`. Run the two executables one at a time for an A/B comparison, then pass both CSV files to [performance.py](../../../../Tools/performance.py).

```sh
"Play/Bottom to Top.app/Contents/MacOS/BottomToTop" --bench --tour --frames 540 --out Build/MyTour
```
