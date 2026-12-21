# Reading the road

The route now has 101 approach diagrams, 28 regional borders, 26 motorway gantries and 80 destination signs. The diagrams follow the road connections at each circle. Milton Keynes accounts for 60 of the approaches, with a separate reading for every incoming arm. Truro has an extra approach on the eastern arm.

[Along the route](lettering.jpg) · [Five new overhead mounts](mounts.jpg) · [From the driving seat](cabins.jpg)

## What changed on the second drive

Five diagram posts along crowded approaches had ended up on the opposite side of the road. A new cantilever holds the diagram over the approach lane from a foot on the left verge. The lowest overhead fixture clears the road by 5.22 m. Shifting the rear-view mirror over the centre console gives a clearer view from the right-hand seat. Navigation instructions and job progress now sit above the map in this view.

* [Panel views](panels.csv) compare the earlier road and new enamel signs. [Overhead pairs](poles.csv) show the change to the five cantilevers. The local images are in `Preview/Wayfinding/Studies` and `Preview/Wayfinding/Masts`.
* [Sightlines](sights.txt) test fixed scenery between the driver and 13 points on each panel. One of 302,445 probes hits an obstruction on the Exeter approach at 33 m. Each approach still has a clear view of the whole sign.
* Across the five cantilevers, eight interiors, 25 distances and 65 samples per face, at least 95% of the panel stays visible in each neutral driving view from 40 to 16 m. At the highest approach speed that interval lasts 0.92 s. These are geometry checks. They cannot tell us how quickly a driver can read the lettering or predict a passing van. [Camera readings](mirrors.csv) include the 15 m and 25 m views.
* The [original suite](first.txt) records the guide counts before the five pole changes. The [final run](checks.txt) covers all 13 groups at the listed revision, including the new mirror and overhead clearance tests.

## Frame time

The [timing file](timings.csv) compares two signed builds on the M5 Pro. We drove the same eight routes at **1920 × 1080, Metal RT** in the order LongCut, Wayfinding, Wayfinding, LongCut. Each run measures 4,320 frames after the warm-up at each location. This is offscreen rendering. CPU includes the game update and encoding. Metal command buffers supply the GPU times. The serial measurement includes the wait for the GPU.

| p99 in ms | Before, first | After, first | After, second | Before, second |
| --- | ---: | ---: | ---: | ---: |
| CPU | 1.39 | 1.52 | 1.72 | 1.44 |
| GPU | 4.38 | 3.91 | 4.03 | 4.05 |
| Serial | 5.55 | 5.43 | 5.78 | 5.34 |

The new tours had higher CPU tails and similar GPU times. The slowest serial frame took 13.79 ms and the highest sampled process footprint was 1,001 MiB. No serial frame in these tours exceeded 16.67 ms. The short warmed tours exclude window presentation and cold starts. See [the longer drive](../phases/) for examples of the stalls those tours can miss.

## Coast to coast

The signed Wayfinding app ran at 1920 × 1080 on Touring, with every fixed simulation tick rendered offscreen. The first process [saved at Leeds](drive-save.txt). A second process [loaded the save and signed the coast book](drive-resume.txt). The automated drive started on foot at the Lizard, entered a Midge, finished jobs 0, 1 and 7, escaped a pursuit and arrived on foot at Dunnet Head. No vehicle contacts or missing centre tiles were recorded. Ten workers generated 14,082 tiles across the two legs.

| Leg | Frames | CPU p99 | GPU p99 | Serial p99 | Peak process | Peak Metal |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Lizard to Leeds | 53,965 | 1.62 ms | 2.58 ms | 4.18 ms | 417 MiB | 124 MiB |
| Leeds to Dunnet Head | 71,753 | 1.53 ms | 2.29 ms | 3.59 ms | 444 MiB | 140 MiB |

[Five serial frames](slow.csv) exceeded 16.67 ms. Both processes had a cold first frame, 30.90 ms and 27.42 ms. The other three ranged from 17.85 to 19.06 ms. GPU timestamps never exceeded 7.94 ms. Window presentation and writing screenshots are outside the timed intervals.
