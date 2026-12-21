# Grid fifteen

[Choose a loop](01-east.jpg) in the book at V6, chase [Kit's recorded Vesper](04-ghost.jpg), pass [through H6 a second time](05-crossing.jpg) and [post a time](07-result.jpg).

The [fleet sweep](cars.txt) covers sixteen complete laps with unmodified vehicles under the simulation's normal driving controls. The [west](west.txt) and [east](east.txt) logs come from a signed app running both loops at 1920 × 1080 on Metal RT, with every simulation tick drawn. A fixture supplies a car at the line. Simulated DualSense input drives the live session, including a dismount failure, retry, a stop to save and reload on the seventh split and a complete timed run. The time and medal in the app include the fraction of a second that we waited to see the ghost pull away.

A same-frame comparison switches off only the ghost geometry. The competitor uses a separate depth and alpha pass. Its triangles stay out of the ray tracing acceleration structures, and it cannot hit the player. The game records ten steering and body poses per second and interpolates the heading along the short arc.

Run `./sim.sh --grid` for the fleet test. Run `./run.sh --grid --every --quality 3 --out Build/CircuitWest` and repeat with `--east` and a separate output folder for the signed app checks. The app writes a throwaway test profile beneath each output folder.
