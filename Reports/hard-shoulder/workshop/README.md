# Service bay

The camera uses the bounds of the current car in its original model coordinates. A separate wheel lens shows the actual geometry at the front axle. The workshop uses the same body, paint, glazing and wheels as the street. Buying an item updates the car record. Moving the selector changes only the preview.

| [Paint preview](hatch-paint.png) | [Kestrel on the lift apron](classic-rear.png) |
| --- | --- |
| ![Midge in custard yellow](hatch-paint.png) | ![Rear quarter with new wheels](classic-rear.png) |

## How much does it cost on the road?

A first attempt put indoor lights in the outdoor fragment shader. On a 360-frame sample in each of eight locations the mean GPU time rose from 2.644 to 3.093 ms. The revision in `7c89873` separates the shop shaders. It uses a cached mesh and acceleration structure for the room. Four finite shadow rays can test the ceiling fixtures, with a closest-hit query for shiny surfaces and windows. The raster preset uses a contact term and analytic highlights.

The table shows the repeat test on an Apple M5 Pro. Each run used **1920 × 1080 Metal RT**, 420 measured frames and 90 discarded warm-up frames at each of eight locations. These are offscreen GPU command buffer timings during actual movement. The serial wall time includes simulation, CPU encoding and waiting for the GPU.

| Run | GPU mean | GPU p99 | CPU mean | Maximum wall time |
| --- | ---: | ---: | ---: | ---: |
| [Prior build](ServiceSplit-1-Lifts2.txt) | 2.628 ms | 4.188 ms | 0.493 ms | 6.619 ms |
| [Workshop](ServiceSplit-2-Workshop3.txt) | 2.685 ms | 4.299 ms | 0.597 ms | 6.666 ms |
| [Workshop](ServiceSplit-3-Workshop3.txt) | 2.655 ms | 4.297 ms | 0.582 ms | 7.006 ms |
| [Prior build](ServiceSplit-4-Lifts2.txt) | 2.702 ms | 4.345 ms | 0.613 ms | 7.797 ms |

Across these 13,440 frames, the two means for each version average to 2.665 and 2.670 ms. None of the measured serial frames exceeded 16.67 ms. The comparison uses the passenger checkpoint and the new workshop build. It covers eight samples of road conditions and excludes loading and window presentation. First use of the workshop itself can take longer, as shown in the [individual capture timings](../missions/workshop.txt).

To repeat, run the game executable with `--bench --tour --quality 3 --frames 420 --out Build/Moving`. Use a separate output directory per run. The tests in [Touring](../missions/workshop-touring.txt) and [Metal RT](../missions/workshop.txt) each check 36 angles on nine models, along with preview, purchase, cancellation, save, reload and the return to the street.
