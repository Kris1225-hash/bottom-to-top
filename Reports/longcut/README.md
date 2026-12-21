# The long cut

In Milton Keynes the rider starts outside Freehub and chooses which of two archives to visit. Both stories end at the courtyard, where the job changes from riding a bicycle against the clock to operating a mechanical film projector. [How to play](../../README.md#the-long-cut).

## In the square

* [The last light](light.jpg) sends a boat through a storm towards a lighthouse.
* [Night post](night-post.jpg) follows the mail train over the arches by moonlight.
* [The governor](governor.jpg) shows current, target and upcoming speeds. The film can be stopped, saved, resumed or torn.
* [The audience](courtyard.jpg) sits on the canvas chairs at [different heights](people.jpg). The leg rig keeps feet on the paving.
* The two murals on the [path to Starlight](passing.jpg) preview the programmes. The [gardens](gardens.jpg) frame the rear entrances. Individual tile meshes clip the cycleway, badges and connecting paths to the existing terrain.

Both five-shot shorts are animated at run time. The game draws the projected image in perspective on the cloth. It uses the same frame counter as the take-up reels, projector sound and speed check. A free repeat performance runs under an automatic governor and pays nothing.

## Verification

The [Whistle](whistle.txt) and [Starlight](starlight.txt) logs come from separate runs of the locally signed LongCut app. Each starts on foot, uses simulated DualSense inputs via the game's controller mapping and steers the bicycle through the normal physics. Each also tests a manual save and reload during the return leg and again while the film is rolling. Neither run sets the rider's position between accepting the job and collecting the fee. The [base bicycle test](plover.txt) covers a wet evening in free roam. [Additional checks](tests.txt) cover both failures, retry, close clearance, bell timing, giving way, stepping away from a damaged print and migrating older road books.

| Run | Ticks rendered | Ride out and back | Fee | Contacts | Tears | CPU encode p99 | GPU p99 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Whistle, daylight | 5,105 | 159.44 + 158.92 m | £1,150 | 0 | 0 | 1.33 ms | 4.14 ms |
| Starlight, wet night | 6,762 | 325.96 + 209.27 m | £1,700 | 0 | 0 | 1.04 ms | 5.54 ms |

The [timing sheet](delivery.csv) includes every tick at 1920 × 1080 with Metal RT on the M5 Pro. The “all” rows include synchronous scene preparation on the first frame. First GPU times were 124.84 and 20.74 ms. No later CPU encode or GPU measurement exceeded 16.67 ms. Peak sampled process footprints were 964 and 960 MiB respectively. GPU time comes from Metal command buffer timestamps. The app ran offscreen at fixed simulation steps. Its encode measurements exclude the GPU wait, game update, presentation, PNG export and video encoding.

## Model comparisons

* [37 placement checks](club.csv) match the cinema, posts, furniture, archives and murals to the earlier empty courtyards at `5b927c0`.
* [19 garden checks](spring.csv) compare the planted quarter to `02e07de`. The script verifies the same resolution, camera, clock, time of day and rain.
* Local full-size pairs are under `Preview/LongCut/Club` and `Preview/LongCut/Spring`. The edited gameplay clip in `Preview/LongCut` omits two stretches of riding. The performance runs are separate and complete.

## Driving comparison

The [alternating tours](timings.csv) use the signed CycleKit and LongCut builds in A B B A order, starting each of eight moving road fixtures with a 90-frame warm-up and sampling 540 subsequent frames. Both use the same M5 Pro and native 1920 × 1080 Metal RT preset. GPU p99 was 4.03–4.44 ms before and 4.19–4.22 ms after. The largest measured Metal allocation in both versions was 202,489,856 bytes. The tour includes V6. The delivery tests above measure time spent inside the square.

[Two serial samples](stalls.csv) among 8,640 new-build frames exceeded 16.67 ms, both in Sheffield on the second run. They took 28.54 and 20.04 ms including the GPU wait. GPU durations were 3.63 and 4.00 ms. The measurements do not isolate a cause. Both old-build tours had zero over-budget samples.
