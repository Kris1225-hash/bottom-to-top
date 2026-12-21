# Wren 24

[River Street depot](depot-kerb.jpg) · [Clearing the wheel arches](wren-offside.jpg)

The Wren is an original 7.36 m low-entry bus. A 26 m/s governed speed, short wheelbase, low-revving six-cylinder sound and high seating position distinguish it from the Atlas. The right service door is cut from the shell. Both passenger leaves move 76 mm outwards before sliding apart. The courier boards from either side.

## First road test

* The initial body had a continuous undertray and wall lining behind the wheels. [WheelWells.swift](../../Tests/WheelWells.swift) clips the body triangles to a slab inside each tyre and checks radial clearance. The initial model failed at both articulated levels. Both revisions of the cut are visible in [14 matched pairs](revision.csv) in `Preview/Wren/Wheels`. The second model passed at neutral and at both steering limits.
* [24 camera matches](depot.csv) compare the new stand with the old road and the bus with the existing Atlas as a size reference. The pictures in `Preview/Wren/Depot` use the same camera and clock. There was no passenger bus in that earlier build.
* In [two boarding cycles](doors.txt) the app saved and reloaded during four different transitions, including a walk around the bumper. Older road books get the additional vehicle once. [Tests](tests.txt) cover a saved pedestrian in the bay and a retry point with a car already there.
* The signed Wren/Driver build [crossed the Kessock bridge](kessock.txt), saved at the inn and returned to the A9 with full vehicle health, zero contacts and zero pedestrian hazards. The 5,268 timed steps include 722 on foot. At 1920 × 1080 on M5 Pro, Metal RT measured 1.15 ms CPU encode p99 and 3.59 ms GPU p99. Peak process footprint was 961 MiB. The maxima were 26.64 and 20.06 ms respectively. This offscreen verification includes startup frames and ran alongside the suite. It does not measure display refresh.
