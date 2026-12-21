# Inconclusive presentation experiment

The first [two release windows](../measurements.csv) reported zero dropped presentations in the measured range. There were a number of 10 and 20 ms gaps either side of the 15 ms target. A separate [experimental build](experiment.diff) tried changing the scheduling of present calls. It logged the interval between entering the draw callback and actual presentation for each valid timestamp. That interval measures part of the rendering pipeline. It excludes input device and screen scanout time.

Each run requested 710 frames on Touring. The sample range consisted of 627 submitted buffers. The compositor reported the following counts with zero for the presented time. Zero cannot be used as a timestamp.

| Variant | Scheduling | Zero stamps | Valid intervals |
| --- | --- | ---: | ---: |
| [Control](SnapNow.txt) | Normal immediate present | 576 | 50 |
| [Hold](Hold145.txt) | 14.5 ms minimum duration | 587 | 39 |
| [Lead 1](Lead105.txt) | Timed, 10.5 ms ahead of the callback grid | 541 | 85 |
| [Lead 2](Lead155.txt) | Timed, 15.5 ms ahead of the callback grid | 627 | 0 |

Even the control had too few usable stamps to compare frame pacing or draw-to-display delay. The results do not explain why the submitted frames went unpresented. The original settings and code remain in the playable build. The CSV files in this directory contain the raw experiment records. They are excluded from the release frame rates.
