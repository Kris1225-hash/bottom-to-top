# Roundabouts and merging

Run `./traffic.sh --long` from the source folder to rebuild the CPU test executable and replay 48 separate trips. The short command `./traffic.sh` runs the first 12. Set JOBS to choose the number of simultaneous journeys. The initial bundle build and Metal rendering are separate checks.

Each run begins on foot. The only variation is the random stream for vehicles. Pedestrians and particles have separate streams. The test feeds movement and action inputs through the same simulation as the Mac app. It accepts Dead air, delivers the tape, starts Borrowed time, evades the patrol, saves to its own directory and reads the save back, completes One last signal and signs the coast book on foot. A result passes only with those three missions, a saved journey, an escape and arrival within 16 m of Dunnet Head.

The rows in runs.csv use 60 simulation steps per second. Car impacts count civilian vehicle collisions with a relative speed above 4 m/s. Total contacts count the separate damage events after the game's cooldown, including scenery and patrols. Condition is the remaining health of the original hatchback. Stopped ticks include parking for jobs. The test driver also changed, so total collisions measure the whole simulated journey. They do not measure human driving or frame pacing.

With moving rainfall at 813ba74, all 48 journeys completed with 6 civilian impacts and 50 contacts. Drivers now watch for tyre slip and a move across the lane, cap approach speed on the minor road and hold the give-way line even after a short overrun. With the same input driver the [next 48](runs.csv) all completed with 3 civilian impacts and 40 contacts in 6,009,236 ticks. Seed 93587, used by a new game, had zero contacts.

A second set, seeds 9701 to 10500 inclusive in steps of 17, checks how well changes generalise. Use `TRAFFIC_OUT=Build/Reserve ./traffic.sh --reserve` to reproduce [these runs](reserve.csv). All 48 finished, with 6 impacts and 45 contacts. The two sets together cover 12,040,841 ticks.

I also tested a variant of the replay driver that waited longer to merge and actively yielded out of side streets. It finished all 96 trips with one fewer civilian impact but 14 more total contacts and lower mean vehicle condition. The shipping test keeps the earlier input driver so comparisons use consistent inputs. These numbers are from the CPU harness. The packaged two-process drive has its own timing and trace.

The road markings and simulated drivers share one priority list. A named through road takes precedence over a side arm. Drivers crossing divided roads wait for a longer gap. Motorway traffic avoids turning across the reserve at an exit and stays on the main road when overtaking. Queues respond to the horn closer to a turn. The replay driver looks for traffic when pulling away and leaves space behind before returning to the left.

For independent traffic checks, `./sim.sh --junctions` tests live and parked queues, passing, reaction to the horn and siren, holding clear of the live lane and restarting after the circle clears. It checks continuity for 1,725 directed junction and lane choices including the offshore districts. It also tests walking and jumping both ways over every stile on tiles touched by roads.
