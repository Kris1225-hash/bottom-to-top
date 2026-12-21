# Clean build and studio regression

The studio check in `12c8844` tried all six radio selections after saving a mix at Southwave. That save had five available selections. *Flip Side* only becomes available after the marked record job in Truro. The sixth press put the radio on Tide FM and the old test reported “Station selection lost track”. The saved mix had loaded correctly.

Commit `195821c` changes only [StudioQA.swift](../../../../Source/StudioQA.swift). The check now follows the actual tuning order after every button press. It checks the base stations, the player's recording, the market station and both bonuses together. It uses an isolated profile for the unlock combinations. A separate [market run](../../missions/market.txt) checks the real station unlock and its pursuit.

## From Git to the Mac app

I extracted `git archive 195821c` in a fresh project directory with no prior Build folder. The [clean build](build.txt) baked all three districts and verified the 476 model levels, the 21 photos and two ghost recordings. After packaging, 100 of the 101 files matched the previous archive byte for byte. Only the executable changed.

All [13 test groups](suite.txt) passed on this fresh checkout, including [810 job checks](jobs.txt), [108 ferry departures](ferry-road.txt), [the mainland simulation](trip.txt), the field jobs in [wheel](wheel.txt) and [bells](bells.txt) order and the [renderer](renderer.txt). The remaining test logs match their [earlier copies](../../checks) after stripping surrounding whitespace.

The extracted app [rendered on Cruise and Metal RT](metal.txt). It also passed the [gallery](gallery.txt), [Metal RT studio](studios.txt) and [Touring studio](studios-touring.txt) checks. Each studio test used 1,270 input frames, visited both buildings on foot, tested camera clearance at the desk, cancelled a take, rejected a one-track edit, remixed, broadcast, saved and resumed. Only the first submission earned £250.

I compared the [49 labelled PNGs](../frames.csv) from the extracted app with the preceding gallery and both studio tests from the clean build. Forty-eight matched byte for byte. The only differing file was the ferry with reflection rays active. Fourteen of 2,073,600 pixels changed, by up to two channel values out of 255. Toggling reflection rays still changed 310,826 pixels by more than eight levels in that scene.

Run these checks from the project directory with the path to the extracted app after `--app`. Omit the case names to run the whole set.

```sh
python3 Tools/CheckStops.py --app "Play/Bottom to Top.app" studios studios-touring gallery
python3 Tools/CheckStops.py --audit Reports/release/archive/recheck studios studios-touring gallery
```

See [the results](checks.txt) and the [release report](../../README.md).
