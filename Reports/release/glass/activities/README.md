# Activity checks in the unzipped Mac app

[28 of 28 cases](batch.txt) completed successfully. The checks launched the [signed build](../package.txt) in separate processes with isolated profiles. They exercised the same scenarios as [the preceding batch](../../archive/activities/README.md). Some ran while the gallery, source build and additional boating checks were in progress. The timings in this directory include that load.

* [Penryn](pilot.txt) rendered every one of 14,279 ticks. The [night run to Tresco](soundings.txt) rendered 13,503. Both used the new windscreen, including the [repeat at full cadence](../launch/README.md#checks-with-spray-at-every-step). [Flower freight](flowers.txt) kept both straps intact and followed the aircraft back to its stand in 29,153 steps.
* In [Coinage Market](market.txt) the player followed the B3274 and escaped two patrols. The [A30 attempt](market-retry.txt) failed after three scratches, restarted, loaded a manual save at the turntable and delivered the record. Each earned £2,200.
* Both [west first](grid-west.txt) and [east first](grid-east.txt) earned gold in Milton Keynes. The [bicycle](cycle.txt) and [film night](cinema.txt) also passed.
* Both Sheffield bus runs loaded a save at stop three. [Wicker](wicker.txt) had ten riders over six stops. [West Street](bus-cabin.txt) had eight riders over five stops. The [crane](crane-west.txt) and [M1 escape](crane-m1.txt) checked suspension of the load during a pad disconnect.
* [Door tests](doors.txt) restored 36 saves during transfers. [The studios](studios.txt) and their [Touring repeat](studios-touring.txt) checked all four combinations of bonus stations, with one £250 reward in each save profile.
* [Metal RT](gallery.txt) recorded render-stage ray tracing. Closest-hit reflections changed 310,826 pixels at the ferry and 368,667 in wet Truro. [Both headlamps](headlamps.txt) and the [streetlights](streetlights.txt) kept their daytime controls unchanged.

See [the activity index](../../missions/README.md) for the rest of the scenarios. Run `python3 -B Tools/CheckStops.py --audit Reports/release/glass/activities --original` to audit these records without rendering them again.

## Changes since the previous build

The [raw comparison](frames.csv) includes 683 labelled frames plus two separate streetlight masks. Of the 683 captures, 603 matched byte for byte. Of 848,644 changed pixels, 848,434 are in the Penryn and Tresco tests. A further 150 are in the view at Penryn at the start of flower freight. The other 571 frames differed by 60 pixels in total, three by more than eight levels in any channel. The two masks also varied at ten pixels.

The [draw counts](geometry.csv) show two fewer triangles in the ray structure in 93 views of the launch. Each still drew the same total number of triangles. The Orkney walk-on screenshot had 24,548 more triangles in the draw list than before. Every pixel in that view matched.

The image check flagged twelve pairs for review. Each shows the change to the launch's windscreen. Each row below contains two pairs, with the previous build on the left of each pair and the current one on the right.

![Twelve matching views of the daytime Penryn run and the night passage to Tresco](helm.jpg)
