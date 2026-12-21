# What happens away from the main road

The [28 package checks](verified.txt) include 683 labelled frames. Each case launches the game in a separate process with its own saves. These are automated inputs using the packaged game. Some start at the relevant stop, with a parked car or a camera already set up. The [two-leg journey](../README.md#the-lizard-to-dunnet-head) starts at the pub and drives the whole route.

![Sixteen checks from the driver's door in Truro to the dartboard on the Black Isle](stops.jpg)

The first batch used the signed game at `12c8844`. The studio fixture in that batch assumed every station was available. The [correction and retests](../archive/recheck/README.md) at `195821c` cover the two studio results here. There were no changes to gameplay, rendering or assets between these two builds. A [second run of all 28 cases](../archive/activities/README.md) used the same signed executable throughout. Some checks shared the Mac with other work such as a clean compilation. Use the [separate profiles](../README.md#all-four-presets) for performance comparisons.

## Cornwall and offshore

| Check | What had to happen |
| --- | --- |
| [Driver and passenger doors](doors.txt) | Board and leave from both sides. Restore all 36 saves taken during transitions across 18 cycles. |
| [Studio, Metal RT](studios.txt) and [Touring](studios-touring.txt) | Walk into Southwave and Tide FM, test both cameras, edit with mouse and pad, broadcast and reload. Check station order and one £250 first payment. |
| [Iron and bronze](fieldwork.txt) | Aim the recorder at each source and bring the sounds to the mixing desk. This short test cuts between locations. |
| [Record via the B3274](market.txt) | Find the right sleeve in Coinage Market, cue the record, lose both patrols and collect £2,200. |
| [Retry via the A30](market-retry.txt) | Scratch the record three times, restart with the same sleeve, save at the deck, correct the cue, escape and unlock Flip Side. |
| [Pilot boat](pilot.txt) | Leave Penryn, reload, pass through the arch at the Lizard twice and walk ashore back at Penryn. |
| [Flower freight](flowers.txt) | Cross from Penryn, use the Telegraph road, finish with both straps intact and follow the mail plane back to its stand. |
| [Soundings](soundings.txt) | Navigate the inner channel at night, moor on Tresco, match the signals and return the log to Hugh Town. |
| [Ferries](ferries.txt) | Complete two driving paths and one walk-on return for each of Belfast, South Ronaldsay and St Mary’s. All nine runs load a save on the far side. The road tests draw one frame per twelve ticks plus marked shots. |

## Milton Keynes, Sheffield and Leeds

| Check | Result |
| --- | --- |
| [West first](grid-west.txt) and [east first](grid-east.txt) | Abort and retry. Save halfway, reload and finish the 16 splits in 3:30.39 and 3:04.89. No contacts or time off the course. |
| [Plover](cycle.txt) | Restore moving and parked bicycles. |
| [The long cut](cinema.txt) | Cycle to the archive, collect *The last light*, make the delivery and run 1,540 projection ticks without tearing a splice. |
| [Dispatch via West Street](crane-west.txt) and [receiving via the M1](crane-m1.txt) | Operate the magnet twice, pause on disconnect, reload and get the Kestrel through a pursuit to Leeds. The two cars arrived with 55% and 81% condition. |
| [Wicker 24A](wicker.txt) and [West Street 24](bus-cabin.txt) | Resume a mid-boarding save at the third stop. Take ten and eight passengers to Steel End respectively. Both trains departed. |

## Highlands, roads and rendering

| Check | Result |
| --- | --- |
| [Drumochter](drumochter.txt) and [Old A9 and Loch Road](old-a9.txt) | Get out at Blair and photograph two animals. Reload and finish at Newtonmore with the car intact and zero missing centre tiles. |
| [Kessock Bridge](inn.txt) | Follow the wet road at night from the Vesper’s right-hand seat, save on foot at the inn and get back onto the A9. |
| [Last orders](darts.txt) | Reload in mid-flight, go bust and win with double eight. Drive back north with no contacts. |
| [Postcards](album.txt) | Check all 21 photographs, 63 route choices and one payment per card. |
| [Zebra crossings](zebra.txt) | Both cars stop and restart for the courier by day and a pedestrian by night. |
| [Rain](storm.txt) | Drive through the shower. Check spray and the water left on the roads as the storm clears. |
| [Hardware rays](gallery.txt), [headlamps](headlamps.txt) and [streetlights](streetlights.txt) | Isolate reflection and shadow changes at a fixed camera. The dry midday lamp controls match exactly. |

## Repeat the checks

Run the following from the project root. The first command reads the text reports without starting the game. The second uses temporary copies to check that the verifier rejects missing stops, corrupted drives, lost station unlocks and substituted routes.

```sh
python3 -B Tools/CheckStops.py --audit Reports/release/missions --original
python3 -B Tests/ReleaseChecks.py
```

For a new run, use a Mac with Metal ray tracing. Supply a case name from the [list](verified.txt) to test only that activity. Omit the names for the entire sequence. The [runner](../../../Tools/CheckStops.py) makes a new folder under Build and runs cases one at a time. Full captures use about a gigabyte. It leaves each process log, input profile, images and short report together.

```sh
python3 Tools/CheckStops.py --app "Play/Bottom to Top.app" grid-west grid-east
python3 Tools/CheckStops.py --app "Build/Bottom to Top.app"
```

The program exits with a failure if a process fails, the expected events are absent, a frame name repeats, a labelled image has the wrong resolution or the ray geometry disagrees with the preset. In a live run it checks for every labelled PNG on disk, reads its dimensions and checks that the final chunk is present. The offline audit uses the text records alone. A failed job followed by an in-game retry is an expected event in several cases.
