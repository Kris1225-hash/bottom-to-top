# Roundabouts and merging

Run `./traffic.sh --long` from the source folder to rebuild the CPU test executable and replay 48 separate trips. The short command `./traffic.sh` runs the first 12. Set JOBS to choose the number of simultaneous journeys. The initial bundle build and Metal rendering are separate checks.

Each run begins on foot. The only variation is the random stream for vehicles. Pedestrians and particles have separate streams. The test feeds movement and action inputs through the same simulation as the Mac app. It accepts Dead air, delivers the tape, starts Borrowed time, evades the patrol, saves to its own directory and reads the save back, completes One last signal and signs the coast book on foot. A result passes only with those three missions, a saved journey, an escape and arrival within 16 m of Dunnet Head.

The rows in runs.csv use 60 simulation steps per second. Car impacts count civilian vehicle collisions with a relative speed above 4 m/s. Total contacts count the separate damage events after the game's cooldown, including scenery and patrols. Condition is the remaining health of the original hatchback. Stopped ticks include parking for jobs. The test driver also changed, so total collisions measure the whole simulated journey. They do not measure human driving or frame pacing.

The 12 starting seeds had 128 civilian impacts and 11 completions before this change at ad21d45. The first 12 rows here show 2 impacts and 12 completions. At 7ee6552, after adding zebra crossings, the extended set had 36 civilian impacts and 74 total contacts. With the new junction rules and driver it had 4 impacts and 35 contacts in 5,960,333 ticks. All 48 completed in both sets.

The road markings and simulated drivers share one priority list. A named through road takes precedence over a side arm. Drivers crossing divided roads wait for a longer gap. Motorway traffic avoids turning across the reserve at an exit and stays on the main road when overtaking. Queues respond to the horn closer to a turn. The replay driver looks for traffic when pulling away and leaves space behind before returning to the left.

For independent traffic checks, `./sim.sh --junctions` tests live and parked queues, passing, reaction to the horn and siren, holding clear of the live lane and restarting after the circle clears. It checks continuity for 1,723 directed junction and lane choices including the offshore districts. It also tests walking and jumping both ways over every stile on tiles touched by roads.
