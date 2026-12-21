# Packaged activity checks at 195821c

The [single batch](batch.txt) passed 28 of 28 cases on the signed **Bottom to Top.app** at `195821c`. The [delivery checksums](../local.sha256) identify the executable. Every case used an isolated test profile. The process also tested two control schemes at the studio desk, ferry arrivals, saves during a door animation, a disconnect with a magnet holding a load and failure during a record cue.

* [West first](grid-west.txt) and [east first](grid-east.txt) both earned gold with 16 splits, no contacts and no time off the course. Both included a failed attempt and a mid-lap save and reload.
* [The B3274](market.txt) and [the retry on the A30](market-retry.txt) ended with the record delivered and Flip Side unlocked. [Metal RT](studios.txt) and [Touring](studios-touring.txt) passed the corrected radio checks with neither, either and both extra stations.
* [All nine ferry journeys](ferries.txt) included loading a save on the far shore. [Wicker](wicker.txt) and [West Street](bus-cabin.txt) carried ten and eight passengers, reloaded at stop three and finished without a contact.
* [The Metal RT gallery](gallery.txt) again measured 310,826 changed pixels for the ferry and 368,667 for the wet road when reflection rays alone changed. The daytime controls in the [headlamp](headlamps.txt) and [streetlight](streetlights.txt) tests matched exactly.

See [the illustrated activity index](../../missions/README.md) for the full list. Testing the source archive ran concurrently with some cases. The [separate road tests](../README.md) are the performance reference.

## Run-to-run differences

The activity runner checked all 683 labelled 1920 × 1080 frames. The [decoded comparison](frames.csv) covers 26 cases from `12c8844` and two corrected studio cases from `195821c`, with the same game code and art throughout. 667 files matched byte for byte. Of 1,416,268,800 pixel pairs, 5,512 differed and 2,584 differed by more than eight levels in a channel. Two additional street lighting masks had one differing pixel each. The masks are outside those totals.

Two pilot boat views, *17-centre* and *18-through*, account for 2,577 of the 2,584 larger differences. The affected strip at the base of the windscreen is up to 14 pixels high. A diagnostic reflection pass showed the secondary rays entering the console at the foot of the pane. The effect disappeared when the ray offset was reduced. This observation motivated the subsequent change to the launch glass.

[One frame](geometry.csv) differed in triangle count. In the Orkney walk-on check, the draw list fell from 155,332 to 130,784 triangles. All pixels and the result of the landing matched. To repeat the offline checks from the project directory run `python3 -B Tools/CheckStops.py --audit Reports/release/archive/activities --original`.
