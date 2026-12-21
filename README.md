# Hard Shoulder FM

A single-player road trip for Apple silicon Macs. Start on foot by the pub at Lizard Point in Cornwall. Cross Britain at your own pace, take work from the local radio station and sign the coast book at Dunnet Head.

## Start the game

Open **Play/Hard Shoulder FM.app** in the original project folder. **Play/Road book.pdf** has keyboard and DualSense controls, three northbound map strips, sixteen jobs and three ferry routes. Its tabs work offline in Preview. The app, guide and movies are local deliverables. To build the game from a source checkout, run these commands from this directory.

```sh
./build.sh
./run.sh
```

**Play/Hard Shoulder FM - Mac.zip** is the portable local copy. Unzip it and open the app. The archive contains the road book, [first drive notes](FirstDrive.txt) and [credits](ATTRIBUTION.md). Each road book save stays in your home folder.

**Play/Hard Shoulder FM - Source.zip** contains a separate offline copy for editing. Unzip it in a fresh folder and open Terminal there. Use the same build commands above. The [workshop guide](art/WORKSHOP.md#offline-source-copy) explains the editable Blender files and the original artwork reference. To check the unpacked files before editing, run `shasum -a 256 -c SHA256SUMS`.

To package a build yourself, run `./package.sh`. It creates a new zip under Build, unpacks it, verifies the file hashes and signature and runs the extracted executable's asset check. Supply the parent of an app bundle, a new zip path and an optional path to the guide as arguments to change the defaults. For example, run `./package.sh Build Build/Second.zip "Play/Road book.pdf"`. A source-only checkout can build the game without the PDF.

The arm64 build targets macOS 14 or later. It uses the Swift compiler and SDK in Apple's developer tools. Development and testing took place on an M5 Pro. The build imports district data and compiles the game concurrently, then signs the app locally. The Metal shaders compile on the Mac when the game opens. No installer, administrator privileges, sign-in or internet connection is needed to play. The source checkout includes the baked meshes. Blender is optional for editing them.

For a short look at the game, open **Play/Hard Shoulder FM.mp4** for the northbound drive or **Play/B-side.mp4** for a minute of driving, jobs and music. **Play/Two bells.mp4** follows the evening bus. The [film guide](Reports/release/films/README.md) lists the recordings and explains how to reproduce them.

For the model changes, open **Play/Comparisons/Light table.app** and drag left or right on the image. The first four keys on the number row jump to wet Truro, the ferry, night Milton Keynes and Kessock Bridge. [Viewer controls and build steps](art/WORKSHOP.md#browse-the-pairs-on-a-mac) are in the workshop guide.

The original builds and test records used the working title **Bottom to Top**. The repository address, macOS bundle identifier and save folder are unchanged. The [Mac release report](Reports/release/README.md) brings together the complete drive logs, hardware readings, test results and matched artwork. The [Blender workshop](art/WORKSHOP.md) covers editable scenes and export checks.

## Your first ten minutes

1. Choose **Start journey**. Walk over to Nel's call at the pub and press **E** to read and accept *Dead air*. Walk up to the red Midge GT and press **F**.
2. Stay on the left. Follow the highlighted roads to the slipway or press **G** for the cliff studio. Stop, get out and walk the tape to the recipient. Keep the case intact.
3. Take the A3083 through Helston to Truro. Leave the car for Finn's ledgers or choose the marked record. The alarm brings one or two patrols. Try the lanes west of the A30 if you can't break contact on the main road. Wait for the pursuit to clear before delivering.
4. **K** saves a manual road book and **L** loads it. Carry on north or open the atlas and select a detour. **G** also lets you head straight for Dunnet Head while off a job. Sign the book on foot. You can keep exploring after the finish.

## What you can play

The continuous mainland spine runs for **44.52 game km**. Together the roads cover **150.74 km** across 686 road segments in four separate land areas. Layout, scale, grade, junction spacing and sightlines are deliberately compressed. The road atlas is an original game map. Use it only in the game.

| Area | Where to go and what to do |
| --- | --- |
| Cornwall and the south | The Lizard, both studio roads, Helston, Truro, Bodmin, Dartmoor, the A303 and the stones. Deliver a master tape, record the wheel and bells for Tide FM, escape the ledger patrol and race via either timing gate. |
| Milton Keynes and the Midlands | The H/V grid includes 15 clockwise roundabouts. Borrow a bicycle from Freehub, collect a film and run the outdoor cinema. Repair both relay cabinets on foot in either order. Get the signal through with three fuses. Join the Split Club and set a time round the grid. Drive north along the M1. |
| Northern England | Work the crane inside Kelham Works or drive the last bus from River Street to Steel End. Take the Kestrel through a pursuit to the Leeds breakers, then choose the A66 or the rough ridge for a fragile generator. |
| Scotland | Run a quiet forestry delivery around Blair, cross the Highlands and the Kessock-style A9 bridge, then fit a fuse, tune the Brough dial and get the last transmission out from Dunnet Head. |
| Northern Ireland | The fictional Solway freight service takes you or your vehicle to Belfast. Explore 16.12 km of roads and get the press bundle to Larne by Whitehead or the inland A8. |
| Orkney | Board at North coast pier for South Ronaldsay. Take the barriers north through Burray to Kirkwall across 9.62 km of roads. Make a choice at the works or the west beach on the valve delivery. |
| Isles of Scilly | Cross from Penryn to Hugh Town. St Mary’s has 11.48 km of roads and lanes, including the Garrison loop, Peninnis, the northern headlands, two flower farms and a working airfield. Pilot the launch to Tresco and walk to the old lifeboat station. |

There are sixteen timed jobs with failure and restart conditions, nine vehicle types, traffic, walkers, patrols, workshops and postcard stops. The car models have separate handling, grip, speed and power. A quick getaway still needs a few seconds out of sight. Getting boxed in at low speed risks an arrest. Pull into a workshop when the chase is over. Vehicles you leave in a district stay in the road book.

Mainland driving streams continuously. Use **E** at the mainland terminal or follow the marked ramp approach and stop at the yellow boarding line. Loading, ramp closure and unloading are animated once you board. Ferry passages change districts with a brief fade at sea and can be skipped with **E**. Finish or abandon a job and clear your wanted level before boarding. Each ferry serves a selected part of a coast or island. Most UK streets and islands are outside this map. Both radio studios have playable interiors. Most other buildings are exteriors. There is no multiplayer or weapons system.

## Reading the road

The [signs](Reports/wayfinding/README.md) go from the A3083 to the last B855 turn. Green panels announce towns and upcoming roundabouts. At a roundabout, read the arrows clockwise from the stem. The little gap shows the final quadrant. Yellow numbers name the road at the exit. In Truro the eastern arm branches to both the harbour and the A390. Blue gantries name the town ahead and the next place beyond. The coloured arched plates change with the landscape in either direction.

There are 235 of these panels, including 101 junction diagrams. The Milton Keynes grid uses H numbers across town and V numbers up and down it. **V6 north** keeps you on the main run through five circles on the way to the M1. In the driving seat the rear-view mirror sits over the centre console. Look just above the minimap for job details and turns.

## Back lanes

Walk round the back of a terrace when the street lights come on. Nine regional buildings now have kitchen windows, service doors, drainpipes and individual stone paths. The [Cornish terraces at dusk](Reports/backlanes/lamplit-granite.jpg), [Midlands brickwork](Reports/backlanes/kitchen-brick.jpg), [Highland croft](Reports/backlanes/backlane-croft.jpg) and [Orkney cottages](Reports/backlanes/lamplit-island.jpg) use the same architecture on both sides of the building. The paths follow the actual ground triangles. The houses are exteriors and the rooms are a shader effect. See [36 matched views](Reports/backlanes/matched.csv) and [which faces changed](Reports/backlanes/rear.txt).

Look for [fresh washing](Reports/yards/yard-airer-harbour.jpg), [rosemary and nasturtiums](Reports/yards/yard-herbpair-granite.jpg), [bins](Reports/yards/yard-wheelie-brick.jpg) and [split logs](Reports/yards/yard-logshed-harl.jpg). The 5,292 new objects have solid footprints. All 7,870 door routes retain clearance from them. [Older road books](Reports/yards/clearance.txt) move a displaced player or car onto clear ground. There are [42 paired views](Reports/yards/matched.csv). The [four alternating 1080p Metal RT tours](Reports/yards/timings.csv) sampled eight locations for 540 frames each after warm-up. The timing columns are in milliseconds and the [slow frames](Reports/yards/stalls.csv) include the wait for completion.

## Street planting

The upright [hornbeams](Reports/avenues/avenue-truro.jpg) and [small-leaved limes](Reports/avenues/avenue-v6-lime.jpg) use the district’s existing trunk positions. Cast [ironwork](Reports/avenues/grate-belfast.jpg) goes only on level flags. [Terrain and pedestrian checks](Reports/avenues/terrain.txt) and [matched views](Reports/avenues/matched.csv) cover the new models. The 1080p Metal RT tour took 2.56 ms GPU on average [before](Reports/avenues/before.txt) and 2.55 ms [after](Reports/avenues/after.txt). Two [serial frame times](Reports/avenues/stalls.csv) including waits exceeded 16.67 ms on the A9 in the second run. These are offscreen measurements.

## North Kessock

Heading north out of Inverness, take the first left after the bridge. Follow **Ferry Road** downhill past the rail. Park on the seaward side and walk up to [The Old Ferry](Reports/northkessock/ferryinn.jpg) for a view back towards the cable stays. The stone quay runs out at the second red net loft. There is space to turn a lorry there. Give way to the A9 when you come back up. You can set a pin on the quay in the atlas. The old ferry is the inn’s name. There is no ferry service at this stop.

The simulation [tests 96 departures](Reports/northkessock/traffic.txt) with different timings. The packaged app accepts `--kessock --every --vehicle 1 --drivers-eye --night --rain --quality 3 --out Build/Return` for the [cockpit run](Reports/northkessock/vesper.txt). Choose vehicle 0 through 7, or add `--delay 0.35` to change the merge timing. Each run parks, walks to the door, saves and reloads on foot, returns to the car, turns around and joins the northbound lane.

## Last orders

Pick **The Old Ferry** from **Map → Services** outside a job. Leave the car on Ferry Road, step inside the pub, turn left and stand at the brass line. Press **E** or **Cross**. Use **A / D** or the D-pad to choose a [301 match against Isla](Reports/lastorders/05-invite.jpg) or practice. Both are free.

* Use **WASD**, the arrows, the left stick or the D-pad to aim. Hold **Shift** or **R1** for finer control.
* Tap **E** or **Cross** to draw. Tap again to throw when the moving dot passes the crosshair. The dot shows where the point will land. Thin inner rings score triple, thin outer rings score double. The outer bull counts 25 and the centre bull counts double 25.
* Take three darts per visit. Reach exactly zero on a double. [A bust](Reports/lastorders/13-bust.jpg) takes back the whole visit if you go below zero, leave one or finish on a single or treble. The lower right shows a possible [checkout](Reports/lastorders/14-double.jpg). The first win pays £301. Repeat wins pay £75.
* **F** or **Circle** steps away and keeps a match open. **R** or **Square** asks before wiping a match. **K / L** save and reload the whole trip, [even in flight](Reports/lastorders/09-flight.jpg). **Options** pauses. Practice ends when you leave.

Up close, look for [Isla](Reports/lastorders/face-isla.jpg) and the [courier](Reports/lastorders/face-courier.jpg), [dock worker](Reports/lastorders/face-dock.jpg), [listener](Reports/lastorders/face-mix.jpg), [townsfolk](Reports/lastorders/profile-town.jpg) and [regular](Reports/lastorders/profile-satchel.jpg). Each has a separate head, open eyes and closed eyes. The [opponent’s shoulder](Reports/lastorders/11-aim.jpg), elbow and hand lift with the [dart](Reports/lastorders/brass-tip.jpg) before [release](Reports/lastorders/11-throw.jpg). The engine follows the same landing point used for scoring. See the [25 matched camera pairs](Reports/lastorders/portrait-match.csv) and the [eight-stop Metal RT test](Reports/lastorders/tour.txt).

Run `--darts --bust --rain --every --trace --quality 3 --out Build/Thistle` for a [return trip from the A9](Reports/lastorders/round-trip.txt). It uses simulated DualSense input at the board. Use `--keyboard` to play the [keyboard route](Reports/lastorders/keyboard.txt), `--lose` for [Isla’s checkout](Reports/lastorders/defeat.txt) or `--bar-only` to start outside the pub. Add `--movie` to record highlights with stereo sound.

## Borrowed time

Meet Finn on foot outside [Coinage Market](Reports/markets/coinage.jpg) in Truro. Choose with **A / D** or the D-pad and confirm with **E** or **Cross**. The ledgers pay £1,250 and give you 150 seconds. The record pays £2,200 and gives you 185 seconds including your time inside.

For the acetate, find the clockmaker at the back of the hall. Take the sleeve to [Flip Side](Reports/markets/rackwax.jpg) by the entrance. Read the three bands in order. Choose the next band with **A / D**, the D-pad or the shoulder buttons. Wait for **DROP NOW** as the gold arc passes the needle, then press **E** or **Cross**. Each correct drop adds another part of the track. Three scratches ruin the only copy. Retry from Finn with the same sleeve. **F** or **Triangle** steps back without losing completed cues. **K** and **L** save and restore even while the stylus is descending.

After the third cue get out through any arch, shake the patrols and walk the recording to the lock-up past Bodmin. Use the A30 for speed or head west onto the narrower B3274. Buildings and ridges block a patrol's view. The yellow ring shows their last sighting while they search. Stay clear as the search bar fills. If one unit spots you, the other receives the updated location. Delivering the recording unlocks *Time on loan* on Flip Side, 91.8. Returning to the turntable without a job lets you practise for free.

## Petal to the metal

Take a car on the ferry from Penryn, or walk on and use a car from the Strand. Meet Maz on foot at the [counter](Reports/isles/flower-orders.jpg) in Hugh Town. The short route leads to Telegraph. Choose Pelistry with **G** or **D-pad right** during play, or **R3** in the atlas for a £485 premium. Both growers expect you to get out at the glasshouse.

[Carry the crate](Reports/isles/09-petals.jpg) back to your car. **F** or **Triangle** puts it on a roof carrier. Stay still and tap **E** or **Cross** as the moving line enters each green band. Miss and the cleat sticks briefly. The first strap holds the crate against sideways roll, the second against braking. Leaving the straps loose is quicker. Watch the load indicator on bends, especially on loose ground. The job pays £1,670 plus £6 per remaining point of freshness. A ruined load or an expired clock lets you retry from Hugh Town.

Deliver on foot at St Mary’s Airport. After closing the receipt, press **E** or **Cross** to follow the mail plane from the tower. Move or press the same button to return to the freight counter. The [plane](Reports/isles/20-takeoff.jpg) keeps flying while you explore. It lands back at the strip after a circuit over the sound. The game flies the plane. A second landing on Tresco is reachable in the pilot boat. The other distant island outlines are scenery.

The [Pelistry playtest](Reports/isles/flower-flight.txt) rendered every tick of the delivery and full flight on the Metal RT preset. The [crossing log](Reports/isles/crossings.txt) covers both delivery routes and foot travel on all three ferry lines.

## Inshore launches

Find **Pilot boat** under **Services** in the road atlas. Leave the car and walk down either Scilly ferry lane, at Penryn or Hugh Town. Turn at the yellow **Pilot Boat** sign. Follow the [footbridge](Reports/pilot/01-gangway.jpg) to the lower wooden pontoon. Press **F** or **Triangle** to cast off. The floating launch is separate from your parked car. The two coastal play areas are linked by ferry.

* Use **W / S** or **R2 / L2** for power and reverse, **A / D** or the left stick to steer. The stern drifts around a bend. **Space / Square** slows you to a stop. **C** or D-pad down changes between the stern, high chase and [helm views](Reports/release/glass/launch/README.md). The bow and foredeck are visible through the glass at the helm.
* **M** or **D-pad up** opens the [pilot chart](Reports/soundings/04-chart.jpg). Select a berth or a passage. Use **G** or **D-pad right** to cycle courses or clear the line during free sailing. The dashed line shows the channel and the arrow points to the next leg. You can cut across or leave the channel. Your old road destination returns when you tie up.
* At Penryn, follow the marked channel past the ferry. Follow the Lizard’s coast west to find [the sea arch](Reports/pilot/20-duck.jpg). Watch for submerged rocks. You can pass through the centre.
* From Hugh Town, the second pontoon is on Tresco. Stop alongside it facing either way, below four knots, and press **F / Triangle** to step ashore. The launch stays where you leave it. The pier leads to an old lifeboat house. There are no drivable roads on this island.
* Save and load as on the road. **R** calls the coastguard for a tow back to Penryn or Hugh Town for up to £45. A coastguard course correction turns you inshore near the outer limit.

The [Penryn run](Reports/pilot/penryn.txt) used the signed executable for 14,279 input and render steps including a manual save and reload, both passages under the rock bridge and the return walk. [Hull and boarding checks](Reports/pilot/input.txt) also cover all three landings.

## Soundings

Take the Penryn ferry to St Mary’s. Select **Soundings** under Jobs, leave your car and meet [Joss](Reports/soundings/01-joss.jpg) halfway down the Hugh Town side gangway. Press **E / Cross** to read the offer, then again to accept. There are 5 minutes 25 seconds on the clock.

1. Use **F / Triangle** on the pontoon. The short route runs east of the island. To go west for an extra £625, use **G / D-pad right** before the first successful reading or choose the [Western Channel](Reports/soundings/07-chart.jpg) on the chart.
2. Stop 4–19 m from the yellow float at less than 2.6 knots. Press **E / Cross** to listen. Tap the same button three times, once on each high note when the line is in the [green band](Reports/soundings/16-rhythm.jpg). Moving away drops the connection. You keep good readings.
3. Moor at Tresco facing along the pontoon. Follow the rails through [the garden](Reports/soundings/25-garden.jpg), go inside and press **E / Cross** at the desk. Match the two [traces](Reports/soundings/27-carrier.jpg). **A / D** controls pitch and **W / S** adjusts phase. The left stick does both. When the match holds, press **E / Cross** to lock it. Repeat for the second band. **F / Triangle** lets you step away.
4. Return to Hugh Town, moor, walk up the gangway and give Joss the log. Earn £1,840 plus £80 for each unused miss and any western premium. Three misses across the two instruments, losing the launch, calling for a tow or running out of time ends the attempt. Retry or abandon from the offer point. Saves keep the channel, readings and tuning.

The [inner run](Reports/soundings/inner.txt) and [western run](Reports/soundings/west.txt) exercise both saves and the whole trip. The [course tests](Reports/soundings/course.txt) check nominal hull clearance in both directions and the failure paths.

## Getting in and out

Walk up to either front door and press **F** or **Triangle**. The courier opens the nearer door, steps aboard and takes the right-hand seat. The [Midge](Reports/doors/midge-boarding.jpg) has a low sill. On the [Atlas](Reports/doors/atlas-boarding.jpg) the courier climbs two folding steps. Approach from the bumper and the courier goes round it. Starting to move shortens the animation. Stop below 7 mph before getting out.

The door motion is visual. The seat change happens when the key press succeeds. Save mid-movement and the road book restores the courier seated or standing, with one copy of the vehicle. The doors do not have their own traffic collision. The [near bodies and joints](Reports/doors/rig.txt) are checked separately from the [driving benchmark](Reports/doors/chase-3.txt).

## Drive from the right-hand seat

While driving, press **C** or **D-pad down** to cycle through chase, wide, bonnet and driver views. The original starting view is unchanged. In the seat, look down with the right stick or mouse to see the radio. Release the stick to look ahead again. Hold **X** on the keyboard or **Circle** on DualSense for a full rear check.

The nine vehicles use five Blender interiors with different seating positions. The analogue needles, digital speed, virtual six-speed gearbox, engine sound, paint stripe and radio respond to play. The centre and wing mirrors use live raster cameras on every preset. Look sideways to check the lane alongside. The courier's hands follow the steering wheel through the turn. The road ahead uses your selected renderer. Rain builds up on the windscreen between passes of the wiper blades. Switch the camera back to chase to hear the difference between open street noise and the sound through the windows.

The [Midge](Reports/cabin/0-seat.jpg), [Vesper](Reports/cabin/1-seat.jpg), [Kestrel](Reports/cabin/5-dash.jpg) and [Atlas](Reports/cabin/7-dash.jpg) show the first interior pass and the revised driver view. For measured runs, see [Touring](Reports/cabin/tour-1.txt) and [Metal RT](Reports/cabin/tour-3.txt). The earlier cabin test drove the [first leg](Reports/cabin/first-save.txt) and [second leg](Reports/cabin/first-resume.txt) before the wing mirrors and hands were added.

## V6 after dark

Look for a pink car south of the H6 roundabout on the V6. Walk along the west arcade to see the coffee machine at [Last Cup](Reports/arcade/shutters-lastcup.jpg) and fifteen sleeves in [Second Spin](Reports/arcade/shutters-secondspin.jpg). Cross to the east arcade for [Freehub](Reports/arcade/shutters-freehub.jpg). Look up from the street to see a [coffee cup](Reports/arcade/signs/blade-lastcup.jpg), [chainring](Reports/arcade/signs/blade-freehub.jpg) and [vinyl sign](Reports/arcade/signs/blade-secondspin.jpg) on brackets over the pavement. These three displays are scenery. Each has solid stock and a separate pane of glass, with a local light to illuminate the stock and pavement. The Metal RT preset traces the glass reflections. The first visit with a pre-arcade road book moves any car or walker caught by the new cart or bench to a clear spot.

## Freehub

Look for the chainring sign on the east pavement of V6, just south of H6. You can [borrow the teal Plover](Reports/freehub/plover-side.jpg) whenever you're free of a job. Approach it on foot and press **F** or **Triangle**. Park below 5 mph using the same button. The bicycle stays where you left it, even across saves. The mint ring on the local map marks it nearby.

* Use **W** or **R2** to pedal. Hold **Shift** or **R1** for a burst. The bar under the odometer shows how much sprint you have left. Release the throttle to coast and recover. **S** or **L2** slows you down, then backs up. **Space** or **Square** brakes to a stop.
* **B** or **L1** rings the bell. **C** or D-pad down cycles the three riding views. Try the [shopfront after dark](Reports/freehub/rolling.jpg). The headlamp turns with the fork.
* The [grips](Reports/freehub/grips.jpg), [resting pose](Reports/freehub/01-fit.jpg) and [pedalling pose](Reports/freehub/06-moving.jpg) show the first fit and the glove and helmet pass. Those are matching game fixtures played with synthetic controller inputs. More in [the rider checks](Reports/freehub/README.md).

## The long cut

Walk up to **Freehub** and press **E** or **Cross** to read the job. Accept a 149-second delivery, then mount the Plover. Taking the job brings your borrowed bike back to Freehub. Open the atlas to see the red cycle paths. Use **G** or D-pad right to switch the guidance. You can deliver from either shutter regardless of which line you chose.

| Collect | Call from the saddle | Film | Fee |
| --- | --- | --- | --- |
| Whistle, first turn off the path | Ring once | *The last light* | £1,150 |
| Starlight, take the long way round | Ring twice within four seconds | *Night post* | £1,700 |

1. Slow down at the archive. Tap **B** or **L1** for each ring. Park the bike beside the locker and collect the film on foot at the open shutter.
2. Ride to the square. Park near the projector and walk to the brass dial on its east side. Press **E** or **Cross** to thread the film and stop the delivery clock. Press again to roll.
3. **W** or **R2** speeds up the projector. **S** or **L2** slows it down. Let go to hold the setting. Watch the next speed on the right and match the gold band after the cut. The third torn splice spoils the print. Retry from Freehub.
4. **F** or **Triangle** stops the film and restarts the delivery clock. The print keeps its position and any damage. Save with **K** or resume with **L**, even partway through a show.

You can return on foot to screen a delivered film for free with the speed controlled automatically. Once both are unlocked, switch films with **G** or D-pad right before you start. See [the two shorts and test rides](Reports/longcut/README.md).

## Grid fifteen

Select *Grid fifteen* in the road atlas under **Jobs**. In Milton Keynes, stop a car under the striped arch on northbound V6 between H7 and H6. Press **E** or **Cross**. Choose a course with **A/D**, the arrows or D-pad left/right. Accept, release the controls, then accelerate on green. Leave **Return to road** alone during a lap. Using it or leaving the car ends the attempt.

| First turn | Distance | Gold | Silver | Kit’s Vesper |
| --- | --- | --- | --- | --- |
| West | 4.09 km | 3:40 | 4:35 | 3:42.43 |
| East | 3.90 km | 3:25 | 4:20 | 3:27.84 |

* Drive through the yellow beams clockwise. The next exit and road name are under the clock. H6 is the crossover, so it counts only on the way out. After all 15 gates, drive through the arch heading north. If you miss a beam, rejoin on the approach side.
* The mint car shows Kit’s run, then your personal best on that course. It has no collision. A negative split means you are ahead. You can save and resume mid-lap. **Retry** brings the car back to V6 and keeps your course selection.
* Finish in under 7 minutes 30 seconds for £1,350. Gold adds £950, silver adds £450, and a new personal best adds £150. The first clean finish on each course sets a personal best, even if Kit wins.

## Steel Valley

Find the [Wren 24](Reports/wren/README.md) at the River Street depot in Sheffield, on the north side of the road just west of the melt shop. Approach the passenger side to watch both glass doors open. The driver's side has its own hinged door. Switch to the driver’s seat to see the dedicated steering pod and look left across the ticket reader. Press **F** or **Triangle** to drive. Both doors work when you get out, depending on which side has space. If you park it somewhere else, the road book remembers.

### Clocking off

Find Sal’s **Clocking off** job on the atlas. Get out and stand by the time office at River Street. Press **E** or **Cross** to see the running board. Pick a route with **A/D** or D-pad left/right, then clock in. You have **4 minutes 15 seconds** including the walk to the train.

| Service | After Melt Shop and Picture Palace | People | Base pay |
| --- | --- | --- | --- |
| 24 | West Street, Cutlers’ Row, Steel End | 8 | £1,560 |
| 24A | Crown Works, Wicker Arches, Forge Road, Steel End | 10 | £2,030 |

1. Walk to the front doors and press **F** or **Triangle**. Use **G** or D-pad right to change branch before the doors open at Picture Palace. Leave room for the back wheels at the corners. Smooth braking keeps your passengers comfortable.
2. Listen for the stop bell. Place the **front door** beside the flag on your left. Follow the gap and angle indicators. Bring the bus to a complete stop with **Space** or **Square**. Press **E** or **Cross** to release the doors. A good stop earns £40. The brakes stay locked until everyone is through.
3. At Steel End, let the last passenger out, leave the bus and follow the crew up the ramp. Take the staff to the red lamp. Press **E** or **Cross** to fit it into the box. When the last passenger boards and the lamp turns green, tap twice about half a second apart to release the train. Holding the button won’t do it. A missed pair resets after 1.9 seconds.
4. The ride bonus is worth up to £240. Police attention, serious damage, an empty comfort meter or missing the train will end the shift. Retry from the failure screen. You can save during boarding or even while inserting the staff.

The [cutlery works, grinding shops and rolling mills](Reports/wren/README.md#working-streets) have small-paned windows, painted loading bays and open yards. The clock on each portable workshop follows game time. The passenger train runs to the tunnel and back. You can watch it from the platform.

## Hot metal

Meet Ash on foot in Sheffield. Drive down River Street, park outside the open red-brick melt shop and walk to the black and yellow console behind the rail. The shift lasts **3 minutes 45 seconds**.

1. Move the travelling crane with **WASD** or the **left stick**. Use the arrows or D-pad for small adjustments. Centre the ring on the red chest and let the cable swing to a stop.
2. When the prompt turns green, press **Space** or **Cross** to grab the chest. Lower it onto the wide receiving pad or risk the narrow dispatch pad for **£425** extra. Three misses lock the hoist. Leaving and coming back keeps the miss count.
3. Walk out, take the Kestrel and lose the patrol. Take the A61 to the M1 or double back through the mills towards Barnsley. Both exits work with either pad. At Leeds, turn left through the break in the barrier at the blue **BREAKERS** sign. Stop in the painted bay and hand the car over with at least **35%** health. Keep up to £500 in condition pay on top of £2,200 for the job.

A replay brings the car back to Sheffield with fresh bodywork and your existing paint. Abandoning the replay restores its earlier location and condition. The [dispatch](Reports/forge/dispatch.txt) and [receiving](Reports/forge/receiving.txt) replays start with a parked Midge at the job, simulate a controller disconnect under load, save and reload after the lift, then run the chase and delivery.

## The quiet mile and the deer survey

In Pitlochry, take Iona's receiver north through the gate at Blair. The A9 and the old road meet at the summit. Get out to install the receiver within 3 minutes 25 seconds. Every second above 52 mph after the gate cuts the £300 driving bonus. More than five seconds over the limit in total ends the attempt. A good photo after the gate adds **£250 on delivery**. You can finish without it.

The mainland atlas has a **Deer** tab with nine grazing grounds. Outside a job, select one to pin the nearest road. Slow down before you reach the yellow antlers on the minimap. A horn, siren, fast approach or sprint can scatter the herd. If they bolt, back off and give them time to return.

1. Get out, walk clear of the road, and press **E** or **Cross** near the herd. This camera runs in real time. The delivery clock keeps ticking.
2. Aim with the arrows, mouse drag or right stick. Zoom with **W/S**, scroll, or **R2/L2**. Use **0** or **Triangle** to reset. Keep one calm deer in the centre, with its head, body and feet visible. Leave a little air around it.
3. Shoot with **E** or **Cross**. **Esc** or **Circle** puts the camera away. First records pay £175 per stag and £110 per hind at each clearing. The [fifteen marks](Reports/highlands/herds.txt) belong to your journey. Restarting a job restores its starting marks and cash. Your PNGs stay in the road book's `Photos` folder.

See [the A9 run](Reports/highlands/a9.txt) and [the old road run](Reports/highlands/old-a9.txt) for the two deliveries, both with a stop for photographs, a manual save and reload, and a drive beyond the summit to Newtonmore.

### A9 woods

[Scots pine](Reports/woods/scots.jpg), [larch](Reports/woods/larch.jpg), [silver birch](Reports/woods/birch.jpg) and [rowan](Reports/woods/rowan.jpg) grow in stands from Dunkeld past [North Kessock](Reports/woods/oldquay.jpg). The 101,928 additional trunks are distributed over the full survey area. Each streamed patch shares its tree positions with walking and driving collision. They stay outside the [deer runs](Reports/woods/ground.txt). When opening a journey from before the trees were planted, the game moves a vehicle or walker clear of an overlapping trunk. It does this separately for the current position and the retry point.

* The A9 and the alternate route through [Loch Road](Reports/woods/loch-road.jpg) both pay the same. See the signed [A9 test](Reports/woods/a9.txt), [old road test](Reports/woods/loch-road.txt) and [33 matched camera checks](Reports/woods/matched.csv). Include `--trace` with `--wildlife --from-pitlochry --every` for per-frame update, encode, GPU, triangle, streaming and Metal allocation data. The road trace pauses for the wildlife camera.
* `--bench --tour --pinewood --quality 3 --frames 720` drives six fixtures including dusk and rain. The [initial RT test](Reports/woods/first-rt.txt) had one serial time above 16.67 ms. The [Touring run](Reports/woods/first-touring.txt) had none. The [first longer Dunkeld drive](Reports/woods/DunkeldTiming.txt) caught another at a different location. The [second drive](Reports/woods/DunkeldSecond.txt) and [third drive](Reports/woods/DunkeldThird.txt) stayed in budget. There is a 90-frame warm-up per location. The separate road tests include the cold start, which peaked at 101.42 ms GPU for the RT run.
* The same eight-stop test before and after adding trees, both 1920 × 1080 RT with 2,880 measured frames, gave [2.413 ms](Reports/woods/baseline.txt) then [2.547 ms](Reports/woods/tour.txt) mean GPU time. These are offscreen timings. They exclude the desktop compositor and display cadence.

## Record a radio track

Open the atlas and choose **Services**. Southwave is beside the starting car park. Tide FM is on the Kynance route. Finish your active job and lose any patrols first. Walk through the open door, go behind the desk and press **E** or **Cross**. You hear your four tracks looping at 116 BPM as you make changes.

| Action | Keyboard and mouse | DualSense |
| --- | --- | --- |
| Choose a channel or step | WASD, arrows or point | D-pad |
| Flip the step | Space or click | Cross |
| Rotate a channel by one step | Q or E | L1 or R1 |
| Clear a channel | X | Square |
| Broadcast | Return or click Go on air | Triangle |
| Discard | Esc | Circle |

Change at least one step and keep two or more tracks active. Your first broadcast earns £250. The current mix goes into your road book, plays on 95.7 FM and can be edited again in either studio. **T** or D-pad left cycles the stations.

## Iron and bronze

Look for the tape case outside Tide FM on the Kynance road. This optional job also appears in the atlas under **Jobs**. You can pick it up straight after the west handoff in *Dead air*. The northbound guide will still offer Finn’s pursuit in Truro if you want to head straight up the country.

* You have 6 minutes 15 seconds. Take the A394 through Penryn or the B3297 through Wendron. Visit the [winding wheel at Wheal South](Reports/fieldwork/iron-take.jpg) and the [bells at Truro Cathedral](Reports/fieldwork/bronze-take.jpg) in either order. Press **G** or D-pad right to change your first destination.
* Get out, follow the stone path to the tripod and press **E** or **Cross**. Aim with **A/D** or D-pad left/right. Set gain with **W/S** or D-pad up/down. You can also click the two rails. Keep aim and level green, then press **Space** or **Cross** for a three-second take. You can still correct both settings while it rolls.
* Clipping or losing the signal spoils a take. Three spoiled takes fail the job. Choose **Retry** for a fresh attempt. Save on the street with **K** after a good take. Each clean one adds £180 to the £1,650 fee. A usable take with a short dropout adds £65.
* Walk through Tide FM’s open door and go behind the [mixing desk](Reports/fieldwork/tide-mix.jpg). Change at least one step on Iron or Bronze and leave both tracks audible. Press **Return** or **Triangle** to go on air. The first-broadcast bonus also applies if this is your first mix.
* Both desks now offer **Z** or **R3** to swap the studio drums and keys for the wheel and bells. Your capture keeps the gain, stereo position and bell pitch of individual strikes. The sounds are generated in the game. It never listens to a real microphone.

## Postcards to Nel

Press **O** or choose **Postcards** in the pause menu. Each empty slot has a [local map](Reports/album/album-chart.jpg) and a clue. Choose one to route to the enamel plate or the next ferry. Get out, walk to the plate and press **E** or **Cross**. Each pays £150 once. The album shows the [view](Reports/album/first-print.jpg) and a [note to Tide FM](Reports/album/first-message.jpg) for each of the 21 stops. It uses the same collection saved by earlier builds.

* **Left and right** or **L1 and R1** browse. Up and down skip a row. Click any numbered slot to go straight there.
* **Return** or **Cross** flips a collected card. On a missing card it sets a waypoint when you have no active job.
* **J** or **Square** selects the next missing print. Use **M**, View or the touchpad to open its location in the atlas. From the Cards tab press **O** or **L3** to open the selected print.
* **Esc** or **Circle** goes back.

## Controls

| Action | Keys |
| --- | --- |
| Walk, sprint, jump | W A S D, hold Shift, Space |
| Look around | Drag with the mouse. On foot the arrows also rotate the camera. |
| Interact, accept or retry | E or Return. Esc backs out. |
| Enter or leave a vehicle | F by a vehicle or below 7 mph |
| Accelerate, brake and reverse, steer | W, S, A and D or the arrows |
| Handbrake, horn, rear view, camera cycle | Space, B, hold X, C |
| Recover to road | R costs 8 seconds during a job |
| Garage | E to repair, U to tune, Y to repaint |
| Relay cabinet | W A S D or arrows to select. Q and E rotate. Space or Return tests. |
| Road atlas | M or Tab. Left and right change groups. Up and down choose a stop. Return routes there. |
| Pan, zoom, centre and pin | W A S D or drag, + and − or scroll, Space, J or right-click |
| Cycle active objective or toggle direct route | G |
| Manual save and load | K and L, or F5 and F9 |
| Pause, help, full screen | Esc, /, Command–F |
| Photo mode, capture, hide guide | P, Return, H. Drag to orbit and scroll to zoom. Q and E change the lens, T moves the sun, R cycles rain and 0 resets. These changes stay in photo mode. |
| Radio and mute | T and V |
| Timing overlay and graphics preset | I and 1–4 |

At a zebra crossing, walk up to the striped edge and wait for traffic in both directions to stop. Away from a crossing, drivers react to a person in their lane. A pursuit or horn can send pedestrians running. Anything left in the road can obstruct a crossing. The painted lines, traffic rules and distances are designed for this game.

The game reads extended controllers through GameController. Prompts adapt to the most recent input. **Tab** or **Square** (X on Xbox) switches the Controls page between keyboard and controller. Press **F8** or **fn F8** for a live input test. Hold Options or Menu, or press Return, to continue.

| DualSense | Xbox | Action |
| --- | --- | --- |
| Left and right sticks | Left and right sticks | Move or steer, look around |
| R2 and L2 | RT and LT | Accelerate, brake and reverse. R2 or R1 sprints on foot. |
| Cross and Circle | A and B | Interact or confirm, look back or cancel |
| Square and Triangle | X and Y | Jump or handbrake, enter or leave a vehicle |
| L1 or L3, Create or R3 | LB or L3, View or R3 | Sound horn, enter photo mode |
| D-pad up, right, down, left | Same | Atlas, route, camera, radio |
| D-pad, Cross, Options | D-pad, A, Menu | Navigate lists, accept, pause |
| L1, R1, Cross at a relay | LB, RB, A | Turn left, turn right, test |
| Square, Triangle in workshop | X, Y | Tune, repaint |
| Left stick, right stick, Square, Triangle, R3 in atlas | Left stick, right stick, X, Y, R3 | Pan, zoom, drop a pin, centre, cycle job routes |
| Left stick, right stick, D-pad up or down, Cross in photo mode | Same sticks and D-pad, A | Lens and zoom, orbit, change time or rain, capture |

A trigger held through a menu stays off until you release and squeeze it again. Buttons rearm separately. You can steer, look around, brake or pause straight away, even if a stick drifts. Loss of the active controller pauses street play, the relays, the recorder and the mixing desk. Options also pauses those panels. Circle cancels the panel. **Return to road** in the pause menu ends a timed lap and costs 8 seconds on other jobs.

Use the left stick or D-pad on lists. In Pause, **Show HUD** and **Frame timings** work from the controller. On Controls press Triangle or Y to see the live test. Hold Options or Menu for a second to close it. [Transition tests](Reports/hard-shoulder/controllers) cover held triggers, drifting sticks and double taps across screens.

A [physical DualSense test](Reports/controls/dualsense.png) on this Mac measured [full stick and trigger ranges and 14 buttons](Reports/controls/dualsense.txt). The additional touchpad click shortcut to open or close the atlas has a simulated test. The game does not need touchpad input to play. Only the special launch option `--controller-check --out Build/Input` writes an aggregate input report and screen capture. Normal play and F8 keep readings in memory.

Autosaves and manual saves use separate slots under `~/Library/Application Support/Bottom to Top/Journeys/`. Continue uses the latest readable slot. **Load manual save** explicitly selects the manual slot. Backups protect the previous write. The first preview's road books are readable from their original directory. Test runs use separate profiles. Photo mode writes PNGs to the Journeys/Photos folder.

## Graphics

| Key | Preset | Internal image | Light transport |
| --- | --- | --- | --- |
| 1 | Cruise | 1280 × 720 | Raster, 1536 shadow map |
| 2 | Touring | 1920 × 1080 | Raster, 2048 shadow map |
| 3 | Grand tour | 2560 × 1440 | Raster, 3072 shadow map |
| 4 | Metal RT | 1920 × 1080 | Metal triangle intersectors, sun, twin headlights and street lamp shadows, one reflection ray on reflective surfaces |

The game scales the internal image to the drawable. Metal RT checks device support and pipeline compilation. Road spray, gradients, contact darkening and sky colour are separate effects. See [the first GPU proof](Evidence/metal-proof.txt), [the in-game reflection check](Evidence/Reflections/gallery.txt), [the headlight test](Reports/headlamps/README.md) and [the art guide](art/STYLE.md).

## Reproduce the checks

The [packaged activity suite](Reports/release/missions/README.md) covers 28 cases. Run `python3 Tools/CheckStops.py --app "Build/Hard Shoulder FM.app"` after building to repeat them on a Mac with hardware rays. To check the archived evidence without launching the game, run `python3 Tools/CheckStops.py --audit Reports/release/missions --original` and `python3 -B Tests/ReleaseChecks.py`.

```sh
./test.sh --metal
./test-art.sh --round-trip
./run.sh --gallery --out Build/Gallery
./run.sh --headlamps --frames 540 --out Build/Headlights
./run.sh --lookbook --quality 3 --out Build/Checks/Lookbook
./run.sh --verify save --quality 1 --trace --phases --out Build/Drive
./run.sh --verify resume --quality 1 --trace --phases --out Build/Drive
python3 Tools/CheckDrive.py Build/Drive
./run.sh --crossings --quality 1 --out Build/Ferries
./run.sh --flowers --quality 3 --every --out Build/FlowerFlight
./run.sh --pilot --quality 3 --every --out Build/PilotBoat
./run.sh --soundings --quality 1 --night --every --out Build/Inner
./run.sh --soundings --quality 3 --west --every --movie --sony --fps 60 --out Build/Outer
./run.sh --album --quality 3 --out Build/AlbumProof
./run.sh --walking --quality 3 --out Build/HighStreet
./run.sh --studio --quality 1 --out Build/StudioRaster
./run.sh --studio --quality 3 --out Build/StudioRT
./run.sh --field --quality 3 --out Build/Location
./run.sh --grid --quality 3 --out Build/GridWest
./run.sh --grid --east --quality 3 --out Build/GridEast
./run.sh --plover --quality 3 --every --out Build/PloverDay
./run.sh --plover --quality 3 --night --every --out Build/PloverNight
./run.sh --long-cut --quality 3 --every --trace --out Build/Whistle
./run.sh --long-cut --starlight --night --rain --quality 3 --every --trace --out Build/Starlight
./run.sh --long-cut --starlight --night --rain --quality 3 --movie --fps 30 --out Build/FilmClub
./run.sh --prints --quality 3 --out Build/Shorts
./run.sh --market --retry --quality 3 --every --out Build/Acetate
./run.sh --market --lanes --night --quality 3 --every --out Build/Clays
./run.sh --market --lanes --rain --midge --quality 3 --every --out Build/West
./run.sh --bus --quality 3 --rain --night --drivers-eye --every --out Build/WestStreet
./run.sh --bus --wicker --rain --evening --quality 3 --every --pad-prompts --out Build/WickerArches
./run.sh --bus --wicker --rain --sunset --quality 3 --pad-prompts --movie --fps 30 --out Build/Connection
./run.sh --forge --quality 3 --every --movie --fps 60 --out Build/Dispatch
./run.sh --forge --wide --quality 3 --every --out Build/Receiving
./run.sh --wildlife --quality 3 --out Build/Survey
./run.sh --wildlife --all-herds --quality 3 --out Build/AllHerds
./run.sh --wildlife --from-pitlochry --every --quality 3 --out Build/Drumochter
./run.sh --wildlife --from-pitlochry --old-a9 --every --quality 3 --out Build/OldRoad
./run.sh --verify wheel --quality 3 --trace --out Build/WheelFirst
./run.sh --verify bells --quality 3 --trace --out Build/BellsFirst
./run.sh --doors --quality 3 --movie --out Build/StepIn
./run.sh --doors --approach --follow --quality 3 --out Build/WalkAround
./run.sh --bench --tour --frames 540 --out Build/Tour
./run.sh --benchmark-window 1000 --quality 1 --mute --out Build/Window
```

The two drive commands launch separate application processes. Use the same output directory for both. A test driver sends controls into the normal 60 Hz game simulation, takes three jobs, escapes a pursuit, saves near Leeds, and resumes to the north coast. The drive renders every tick by default. The shorter benchmark uses eight independently initialised stretches. The photo comparisons use controlled scenes, independent of the continuous driving test. The window command opens and closes a real game window.

The [independent drive checker](Tools/CheckDrive.py) reads the event order, counts every rendered tick, checks timing totals and verifies the position across the two processes. It matches the resource readings to the route, checks whether each sample contains ray geometry and recalculates peak process and Metal memory. To test reproducibility, repeat both drive commands with `--quality 3 --out Build/DriveRT` and run `python3 Tools/CheckDrive.py Build/Drive Build/DriveRT`. These checks use the standard test traffic and both 1080p presets.

Both drive commands include `--phases` for detailed timings. The log includes every rendered frame, including the first. The phase CSV retains the first three samples, every 120th frame and any serial time of at least 8.33 ms. The two clocks measure elapsed time and the work of the calling thread. Time on tile workers, time asleep and time waiting on other processes can all contribute to a difference between the clocks. GPU timings come from the command buffer. The serial test waits for each buffer. It excludes PNG encoding and display presentation.

In the first full 1080p RT test with this instrumentation, the [southern leg](Reports/phases/drive-save.txt) rendered 53,956 frames and the [northern leg](Reports/phases/drive-resume.txt) rendered 70,275. The player loaded in Leeds, finished three jobs, escaped one chase and reached Dunnet Head with zero contacts. Of the [nine frames over 16.67 ms](Reports/phases/slow.csv) on the serial clock, two were cold starts. In the other seven the stream reported no uploads or pending builds. Five spent most of their time waiting for the command buffer. On the other two the actor phase took about 15 ms elapsed and roughly 1 ms of main thread CPU. These measurements do not identify the cause of each wait.

The window test logs Metal drawable [presentation timestamps](Reports/display/display-1.csv) in submission order. It lists missing timestamps and frames where the compositor returned zero. On the 200 Hz display the [first Touring sample](Reports/display/window-1.txt) averaged 66.31 displayed frames per second over 816 intervals, including two above 33.4 ms. This sample used the 1920 × 1080 preset downscaled into a 1280 × 720 drawable, muted, over the start of the drive.

The wheel and bells checks drive from the pub, complete *Dead air*, record both locations, save and reload between takes, walk back into Tide FM and broadcast. The shorter `--field` check cuts between locations and tests the controller path, including a disconnect and reconnect during a take. Add `--movie --fps 60` to record that edit without the interruptions.

The grid runs start at the V6 arch and feed simulated DualSense input through the game's controller path. Each tests a failed start, retry, save, resume, ghost, finish and saved best. Add `--every` to render every tick. Use `--movie --fps 60` for an edited lap that omits the retry and save. The two Vesper recordings are generated by running `./sim.sh --kit`. They use the live driving simulation and a speed cap of 23 m/s.

The two `--bus` tests start on foot outside the office and drive through to the departure. Each loads a mid-boarding save at the third stop. The movie uses live-speed cuts between play, passenger views and trackside cameras. `--pad-prompts` shows the DualSense labels. The automated driver feeds simulated controls. `--rain` holds road wetness and rainfall, `--evening` holds the light, and `--sunset` starts the clock at 17:26 and lets it run after sign-on.

To regenerate the movies with the optional Homebrew FFmpeg executable, use `./run.sh --clip --quality 3 --fps 60 --out Build/Reel` or add `--islands` for ferries or `--studio` for a continuous recording session. Recording uses the game's own frames and stereo mixer. No screen recording is required.

## Where to work

* For the optional road book, first run `./sim.sh --guide-data`. This reads the game's network, contract list and locations and writes `Build/tmp/pdfs/roads.json`. Use Python with ReportLab and pypdf installed to run `python3 Tools/Guide.py` on macOS. The guide uses the 21-card album and the system DIN and Trebuchet families. A final check reads all job names, departure points and tabs back from the PDF.
* [Art and Blender](art/STYLE.md) describes scale, silhouette, materials and pivots. Run `./models.sh` to rebuild all the Blender studios and the runtime packs, then `./build.sh`. This step needs Blender 5.1 with Metal available. Set `BLENDER` for a custom executable path. See [the workshop](art/WORKSHOP.md) to edit geometry in Blender and compare frames.
* The album uses photos from this game's Metal renderer. To reprint, run `./run.sh --lookbook --only postcards --quality 3 --out Build/Prints`, then `swift Tools/PrintCards.swift Build/Prints Artwork/Postcards` and `./build.sh`. The camera positions live in [PostViews](Source/PostViews.swift).
* [Mainland](Source/Mainland.swift) defines the spine, towns and branches. [District files](World/Districts) store origin-relative road graphs, lots, ports and vehicles. Register a corresponding mainland port to connect a new one. The bake verifies connectivity.
* The repository includes the [PolyForm Noncommercial License 1.0.0](LICENSE.md).
* [Credits](ATTRIBUTION.md) cover the original geometry, map, music, typography and capture tools.
