# Wren 24

[River Street depot](depot-kerb.jpg) · [Clearing the wheel arches](wren-offside.jpg)

The Wren is an original 7.36 m low-entry bus. A 26 m/s governed speed, short wheelbase, low-revving six-cylinder sound and high seating position distinguish it from the Atlas. The right service door is cut from the shell. Both passenger leaves move 76 mm outwards before sliding apart. The courier boards from either side.

## First road test

* The initial body had a continuous undertray and wall lining behind the wheels. [WheelWells.swift](../../Tests/WheelWells.swift) clips the body triangles to a slab inside each tyre and checks radial clearance. The initial model failed at both articulated levels. Both revisions of the cut are visible in [14 matched pairs](revision.csv) in `Preview/Wren/Wheels`. The second model passed at neutral and at both steering limits.
* [24 camera matches](depot.csv) compare the new stand with the old road and the bus with the existing Atlas as a size reference. The pictures in `Preview/Wren/Depot` use the same camera and clock. There was no passenger bus in that earlier build.
* In [two boarding cycles](doors.txt) the app saved and reloaded during four different transitions, including a walk around the bumper. Older road books get the additional vehicle once. [Tests](tests.txt) cover a saved pedestrian in the bay and a retry point with a car already there.
* The signed Wren/Driver build [crossed the Kessock bridge](kessock.txt), saved at the inn and returned to the A9 with full vehicle health, zero contacts and zero pedestrian hazards. The 5,268 timed steps include 722 on foot. At 1920 × 1080 on M5 Pro, Metal RT measured 1.15 ms CPU encode p99 and 3.59 ms GPU p99. Peak process footprint was 961 MiB. The maxima were 26.64 and 20.06 ms respectively. This offscreen verification includes startup frames and ran alongside the suite. It does not measure display refresh.

## Ten seats and the driving position

* [Saloon before and after](wren-aisle.jpg) and [driver's view](8-seat.jpg). All [21 body views](furniture.csv) and [six desk studies](desk.csv) are available at full size under `Preview/Wren/Furniture` and `Preview/Wren/Desk`. The earlier cab shared the lorry fascia.
* [SaloonTests](../../Tests/SaloonTests.swift) puts 20 character variants into each of ten seats. Moving the bench back, shortening the reach of the front row and tucking the elbows in cleared the wheel boxes and left just over 10 mm to the side lining. The four across the raised rear bench have a higher footwell.
* A vertical yellow rail initially appeared to hang from the windscreen. Its endpoints were still in the vehicle's coordinate system. Applying the driver's eye transform put it back beside the ticket reader. [SignSight](../../Tests/SignSight.swift) now requires at least 62 clear probes out of 65 at each metre from 16 to 40 m on all five approaches, with the driver's head centred and wipers at rest.
* [Driving from the new desk](seat-drive.txt) in the signed app at 1920 × 1080, Metal RT on M5 Pro. The 5,268 timed steps include a stop on foot and a save reload with no contacts or pedestrian hazards. CPU encode p99 was 0.806 ms and GPU p99 2.764 ms. Maxima were 23.450 and 14.793 ms. Peak sampled process memory was 1,002 MiB. This is an offscreen draw of each simulation tick, including startup, while another target was building.

## River Street and Steel Valley

[Time office](river-sign.jpg) · [Melt Shop](cast-stand.jpg) · [Both routes](melt-print.jpg) · [24 camera pairs](stops.csv) · [52 checks](stop-tests.txt)

The 24 and 24A share their first two stops. West Street serves Cutlers’ Row. The eastern branch calls at Crown Works, Wicker Arches and Forge Road. Both finish at Steel End. Each stop is tied to the left kerb of a directed road. A painted stencil, enamel flag and two-column route diagram identify the stop. The rear board and bench have solid boundaries. The front opens onto a clear path past the waiting area.

The first in-game pass exposed a gap in the depot paving on the hillside. Remodelling the ground beneath the slab and testing 105 sample points fixed it. The yellow bay lines now follow each bend. The office dial runs on game time, including in photo mode. The second Blender detail level originally drew only half the dial. The revised model draws all eight segments. Revision 18 checks the main save and the retry point for a new obstruction before restoring either. See `Preview/Wren/Stops` for all paired images.

## Steel End and Moor Gate

[Pennine Rail](pennine-front.jpg) · [Platform bell](halt-bell.jpg) · [25 train views](rail.csv) · [37 station views](halt.csv) · [Both test drives](service.txt)

The motor unit and trailer face opposite directions. Their four pairs of platform doors slide out and apart while all offside leaves stay shut. Tests sampled 100 door poses at two levels of detail, checked 16 wheel treads and sent 504 lines through the entrance apertures. The moving leaves clear the platform edge by at least 46 mm. The largest step on the walk from the pavement up the ramp was 92 mm. The original dispatch marker spawned an extra relay cabinet on the platform. The station now owns its staff box and the test covers both the solid case and the clear space in front.

The first road test of the 24 rang before the last passenger reached the train. The 24A ran into a car approaching from the Don. The driver now waits for the signal, allows for the full bus length at give-way lines and yields to priority traffic. Both services use the same controls and fixed steps as play after spawning outside the depot. Each script saves and resumes partway through loading at the third stop. Loading the same state reconstructs the queue from the stop, door timer and service, keeping fares and stops in sync.

Full-resolution pairs are in `Preview/Wren/MoorGate` and `Preview/Wren/Halt` locally. Groups 67 and 68 have editable Blender sources and checked-in mesh packs. The modelled section of railway ends at the tunnel. It serves the bus connection and is not a train-driving route.

## The last connection

[Passengers at the stop](passengers.jpg) · [The occupied saloon](saloon.jpg) · [Rail correction](rail-revision.jpg) · [Taking the train](vestibule.jpg) · [21 camera matches](riders.csv) · [Rail revision cameras](overhead-rails.csv)

The bus carries the same people all the way from their stop to their assigned train entrance. The [movement test](walking.txt) sampled the two routes with the Wren in its marked docking pose. In the first attempt a head breached the ceiling by 7 cm at the step up. The new motion bends the knees on the last step. The near riders on the back bench had a clear view of a handrail at eye level, so the artist shortened the two overhead rails and added ceiling plates. The modified bus has 4,612 triangles at full detail. The current Blender object, the ten seating positions and the movement are each covered by a test.

[Sound measurements](sound.txt) use the same stereo sample generator as live play. The powered car accelerates away, crosses the rail joints and sounds its horn before entering the tunnel. The return run comes back the other way. Reversing the listening direction swaps the dominant channel. During the off-map section the isolated railway mix falls to zero.

## A staff for the single line

[In the driver's hand](staff-hand.jpg) · [On the platform](handoff.jpg) · [In the box](staff-slot.jpg) · [Matched cameras](staff.csv) · [Fit checks](staff-geometry.txt) · [Service tests](duty.txt)

At Steel End the driver carries the 288 mm brass staff to the machine at the east end of the platform. The brass fitting once had a black rectangle across solid metal. The updated casting has a 33 mm deep recess at both distances. A test traces each unique vertex of the staff into that recess, checks the dark back is present and measures the shortest gap to the rim. Across 744 paths the closest margin was 2.44 mm. The engine solves the arm from shoulder to cuff on foot, opens the thumb and fingers separately, and brings the staff to the slot before the latch sounds. A save includes the 1.13 s insertion clock. A held input cannot turn that action into both bell signals.

The initial wet-start test used a decaying shower. The `--bus --rain` fixture now holds precipitation at 0.56 and road film at 0.74. Both services ran with dry and held-wet conditions. The 205 simulation checks include a reload at the ticket reader, a reload during insertion, a timed-out first bell, and rejection of a moving arrival at 1 mph. [The service checks](../../Tests/BusTests.swift) drive the whole route. The [25 matched views](staff.csv) are posed stills.

## Working streets

[Arbour Road](arbour-road.jpg) · [Wicker Road](wicker-road.jpg) · [Grinders](works-stair-post.jpg) · [Cutlers](works-steady.jpg) · [41 pairs](streets.csv) · [Fit measurements](works.txt)

The survey of the two routes turned up a row of industrial sheds trading as a bookshop and a laundry. Sheffield now has 48 cutlery works, 48 grinding shops and 51 rolling shops alongside 25 smithies. The three new Blender buildings have their own profiles, glazing, loading bays and chimneys. Wet yard slabs fill the space around 170 of these addresses. They follow the terrain and stop at least 3.36 m from the road in the 27,880 perimeter samples. Combined area excluding the foundations is 57,122 m².

Two revisions moved raised metalwork clear of the name boards. The geometry check casts 1,160 rays through the plaques at the two distances with lettering. All 41 pairs use the camera positions, lens, weather and time from the same list, including the views looking in from the railway. See `Preview/Wren/RiverStreet` locally.

## Stocks and the timekeeper

[Smithy window frames](river-door.jpg) · [Sheet rolls](coil-forge.jpg) · [Bar rack](rack-bars.jpg) · [Portable time office](time-end.jpg) · [32 camera matches](stock.csv) · [Measurements](stock.txt)

The first in-engine close-ups showed a white dial without divisions, and the ends of the rolled steel looked like paper. The revised Blender pack draws twelve painted ticks, a separate iron bezel, lap cuts on the coil ends and steel tags. The game turns the hands against its own clock. The [geometry checks](../../Tests/RailTests.swift) exercise all 720 positions in half a day and trace the open bores at the near level. Full-size pairs live in `Preview/Wren/Stock`.

The 87 saddles, 97 racks and 37 stores are solid. Nine points per plinth must fit the hardstand, stay clear of the footway and remain within 25 cm of the ground. Revision 20 moves an old walker, bicycle or vehicle clear of new equipment. The checks [save and reload](shift.txt) both the current journey and the retry point, then repeat the round trip to catch double moves. [All 13 checks](checked.txt) passed together.

## Stepping down

[Door camera probes](door-views.txt) · [Both sides in Truro](boarding.txt) · [Two bells shot list](two-bells.txt)

The first recording at Steel End caught the camera travelling through the bus roof. The character was leaving through the front doors and walking back to a position beside the middle of the vehicle. The new landing is beside the opening with a nominal 85 cm gap. If the driver's step is obstructed, the bus tries the passenger entrance. On duty the pavement side takes priority. The camera arm now extends from the sill for the middle of the movement. The test swept 14,904 camera poses over the depot and eight stops, both sides, four camera choices, entering and leaving. All 7,776 sightlines sampled during the step were clear.

The film follows a complete wet 24A duty, edited to 19 live-speed shots. The ticket reader, saloon and platform inserts use cameras attached to the simulation. They change neither the passengers' paths nor the bus position. The final cut follows the last person onto the train, then the driver’s signal. The west service has a separate night cut with the right-hand cab view in `Preview/ClockingOff/West Street.mp4`. Both use the game's stereo synth.
