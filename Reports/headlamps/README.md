# Twin headlamp test

The parked van and the crossing pedestrian occlude a different part of each headlight. [With both shadow queries](paired.jpg) and [without either shadow query](unshadowed.jpg) use the same car, lens positions, cone spread, weather, camera, clock, materials, reflections and street lamps. [Driving view](chase.jpg) and [brake spill with oncoming traffic](stopped.jpg) use the same junction.

The test freezes the scene and sends the four combinations of left and right shadow queries through the actual game renderer. Each shader ray starts slightly above a lit surface and ends just short of one light. The two sources follow the measured glass positions, road pitch, body pitch and roll. The same geometry supplies triangle intersections and the visible cars. No ray is fired outside a cone. The test counts changes in the world colour target before anti-aliasing, which can move a few edge samples between neighbouring pixels. The saved PNGs in the local test output include the normal final image processing.

The [measured results](headlamps.txt) include an alternating series of 540 frames per condition after 80 warm-up frames. Turning on the two shadow queries increased mean Apple M5 Pro GPU time by 0.184 ms in that overhead 1920 × 1080 scene. Dry noon was bit-identical. A [second test](compared.txt) compares the entire lighting change against the preceding build over 4,320 moving frames per version in eight places. These GPU timings cover command buffers and exclude display synchronisation.

The player's dipped beams cast these two additional shadows in Metal RT. The three raster presets use the same shapes without those ray queries. Red tail spill, street lights, passing traffic lights and blue light flashes are local lighting effects in every preset. Only the player vehicle casts the two new beam shadows.

Reproduce with `./run.sh --headlamps --frames 540 --out Build/Headlights` on a supported Mac. The captures and counters use a private test save directory.
