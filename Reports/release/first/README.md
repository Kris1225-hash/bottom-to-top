# First release candidate on the M5 Pro

This candidate used the game at revision `6066f14`. The later coastal pass touched the ship, Orkney gables, album and diagnostic cameras. Its results are [reported separately](../README.md). The numbers here stay with this earlier executable.

## Two complete road trips

Each preset used the packaged arm64 application at 1920 × 1080. A test driver sent inputs at a fixed 60 Hz. A frame was rendered for each tick, with no wait for a display. Each run began on foot, took a Midge GT and completed *Dead air*, *Borrowed time* and *One last signal*. One pursuit ended in escape. The manual save in Leeds was opened by a second process. Each reached the coast on foot at 27.70 miles, with no contacts and no missing centre tiles. [Twenty views](journey.jpg) show the RT journey.

| Preset and log | Frames | Mean CPU / GPU in ms | Serial p99 in ms | Over 16.67 ms | After first 90 |
| --- | ---: | ---: | ---: | ---: | ---: |
| [Touring south](touring/drive-save.txt) | 53,965 | 0.354 / 1.298 | 3.003 | 1 | 0 |
| [Touring north](touring/drive-resume.txt) | 71,753 | 0.336 / 1.143 | 2.845 | 1 | 0 |
| [Metal RT south](rt/drive-save.txt) | 53,965 | 0.430 / 3.393 | 6.777 | 1 | 0 |
| [Metal RT north](rt/drive-resume.txt) | 71,753 | 0.517 / 2.992 | 6.492 | 27 | 26 |
| [Metal RT north rerun](rt/retest.txt) | 71,753 | 0.594 / 3.165 | 7.282 | 2 | 1 |

The two presets produced identical one-second [south](rt/trace-save.csv) and [north](rt/trace-resume.csv) samples. These include position, velocity, vehicle, pursuit, job state, weather and condition. Measurements exclude PNG export and window presentation. CPU includes simulation and command encoding. Serial includes the wait for completion. GPU uses command buffer timestamps. Parallel work can overlap.

## A hitch approaching Perth

The first RT frame took 197.14 ms. The [Touring log](touring/slow.csv) also records both cold starts. For [RT](rt/slow.csv), 25 of the 26 warm misses were between northings 24,441 and 24,641 m. Frame 25,218 took 147.68 ms elapsed, with 146.83 ms waiting, 36.36 ms of GPU execution, 0.8 ms of main-thread CPU, and no tile uploads or pending builds. Other slow frames spent time in different phases. The clocks do not identify a single cause.

We restarted from a copy of the same isolated Leeds save and compared the trajectory byte for byte. The path matched. The [second northern pass](rt/retest-slow.csv) missed once after warm-up at frame 27,433, northing 24,809 m, with 16.84 ms elapsed and 4.27 ms GPU. The original stall did not recur on that run. Both measurements are retained.

## Art and frame time

[Four alternating tours](paired.csv) compare Wayfinding with Clocking off over the same eight 1080p RT locations. Each location discards its first 90 frames, then measures 540. The average GPU times were 2.74 and 2.79 ms. Neither candidate missed the serial budget during those short warm runs. See [first pair](paired1.txt) and [second pair](paired2.txt). The [earlier comparison](original.txt) uses the stored pre-art baseline. Weather, lighting and gameplay also evolved since that baseline.

The two camera lists cover [36 scenes](streets.csv) and [618 close views](studies.csv). The subsequent [repair pass](../fit/README.md) adds seven more cameras.
