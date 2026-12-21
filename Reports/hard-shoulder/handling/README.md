# On the brakes

## What changed

A light left trigger now scrubs speed. At the same initial speed a ten percent squeeze took off 6 mph in half a second. A full squeeze took off 25 mph. Both used to take off 24. Brake lights and weight transfer follow the actual squeeze. The automatic holds a gear across small speed changes. Let go of the throttle on a hill and the slope matters, including on ramps.

Closing speed and vehicle mass now decide what a traffic impact costs. An overtaking nudge at 60 mph left the driver doing 54 instead of 25. A stopped or stunned vehicle still occupies its full footprint. A parallel scrape no longer kicks all nine vehicle types sideways. The tests include a direct impact that should still cost speed and bodywork.

## Evidence

- [First pass](stock.txt) has ten failures in eighteen checks. [After](after.txt) includes ten more checks of queues, angled contact, reversing and hills. Reproduce the latter with `./jobs.sh`. All 1,501 assertions passed in this build.
- [Six tight bus turns](bus.txt) hold a car still on the exit in three different positions, in both dry and wet conditions. The tightest gap was 89 cm. [Workshop departures](merges.txt) cover both sides of the forecourt. Each driver waits for an actual gap.
- [Road checks](junctions.txt) include 1,921 junction paths and 240 pedestrian crossings. All 5,687 checks passed. The five-lift journey reached the north coast with both reloads and zero contacts in 142,513 simulation frames.
- [Separate traffic seeds](runs.csv) came from `./traffic.sh --long`. All 48 drivers got through the journey in 6,026,735 fixed steps. The logs count 20 contacts including one vehicle impact in seed 287. A pass means the trip finished within the rules. It does not mean the car never touched anything.

These are deterministic driving and simulation tests. The release app's rendered trips, sound tests and display timings have separate reports.
