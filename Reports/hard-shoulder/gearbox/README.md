# The ignition test

The new engine synth models the firing order, paired manifolds, pipe length, the gearbox, overrun, clutch and intake. It follows the pedal and the same gear and revs as the dashboard. The Harbour Cab and the Marten have quite different noises under load. Move the camera from the exhaust to the bonnet to hear the intake come forward.

[Measurements](measurements.txt) cover all nine vehicles at idle and under load, at 44.1 and 48 kHz. The tonal test uses 100 ms windows at 48 kHz after a one-second settling period. It measures the strongest of the first 24 half orders in a mono sum. [All 81 pairs](partials.csv) compare the first exhaust tune with the revised pipe and firing-note control. At 5,310 rpm the cab dropped from 91% to 52% of measured power in a single partial.

Run `./test-render.sh && Build/Render --audio` for the current checks. [Open channel](open-channel.txt) uses the same audio path, including the receiver, passing traffic, the helicopter and cabin acoustics. Its events and clock come from the signed app's `--control --clip --quality 3 --fps 60` run.
