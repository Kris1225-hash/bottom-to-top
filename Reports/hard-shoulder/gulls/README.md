# Off the pier

Ten gulls can leave a perch, wheel overhead until the player moves on and land at the same spot. Look for them at the Lizard, on the Dunnet Head dyke, at Penryn and on the Hugh Town and Tresco pontoons. Others fly over the ports, and a small flock follows the ferries. They respond to footsteps, vehicles and the horn.

The eleven pairs compare identical camera, weather and simulation states with and without the birds. [Standing at the Lizard](01-last-stop.jpg), [webbing on the pontoon](03-webbing.jpg), [over Dunnet Head](09-wind.jpg) and [following Northline](10-wake.jpg) are good places to start. The two camera logs are [reference](reference.csv) and [flight](flight.csv).

The Blender rig has three flight and two perched meshes. Shoulder, wrist and neck joints are animated in the game. [Return flights](returns.txt) cover ten complete departures and landings. [Calls](calls.txt) exercise the synth at 44.1 and 48 kHz including pan, relative motion and silence. Timing here is CPU time per second of generated audio.

Reproduce with `--gulls --quality 3 --match-views` and two separate `--out` directories. Add `--bare-roost` for the reference. Use `swift Tools/Compare.swift` to check each pair.
