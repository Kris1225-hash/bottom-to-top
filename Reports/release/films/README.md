# Bottom to Top on film

The local **Play** folder contains 16 movies and a separate stereo score. They play in QuickTime. The source repository keeps the recording tools, timings and sample frames. The first fifteen movies use recordings of the signed Mac app at `12c8844`. *Through the window* uses the extracted app at `f6687b6` after the glass change. They are automated input runs with Metal RT and the game mixer. The camera changes in the edited highlights. All game shots play at their original speed. The export rate describes the video file. [Measured performance](../README.md#window-presentation) comes from separate runs of the game.

## The mainland drive

![Selections from the 73-second drive](mainland.jpg)

**Bottom to Top.mp4** lasts 73.117 seconds at 60 fps. Its [timings](gameplay-reel.txt) start at the Lizard, follow the Truro pursuit, cross Milton Keynes and finish on foot at the coast book. See [the full uncut route test](../README.md#the-lizard-to-dunnet-head) for the Leeds save and restart. The film itself skips stretches of road.

## B-side

![Twenty frames from B-side](b-side.jpg)

**B-side.mp4** lasts exactly a minute. The [27 chapters](cuts.csv) cut between 14 recordings. The `source_offset_30Hz` column gives the in point in thirtieths of a second, including for the 60 fps source. Each cut uses an integer number of video frames. The stereo sound under it has 1,600 audio frames per video frame. The score plays the game's kick, clap, bass, keys, wheel and bells over 29 bars at 116 bpm. The mix adds location sound with short fades at the cuts. The separate **More films/B-side (score).m4a** has only the music.

**Two bells.mp4** follows the Wren 24 bus through Sheffield on a wet evening. **More films** contains thirteen other recordings, including [two ferry services](ferry-reel.txt), [a studio session](studio-clip.txt), the darts match, the deer, the bicycle and cinema run, the crane, the pilot boat, the mail plane and views from inside the cars.

## Through the window

![Walking onto the pier, passing through the arch and returning to Penryn](../glass/launch/reel.jpg)

**More films/Through the window.mp4** follows the pilot launch out of Penryn, along the coast to the Lizard and back at 60 fps. The film shows the [new windscreen](../glass/launch/README.md) in motion. [The recording log](../glass/launch/movie.txt) lists the cuts and confirms both passes through the arch and the reload at sea. The movie runs 52.317 seconds. The audio measured −24.7 dB mean and −7.0 dB peak.

To capture the same trip from a fresh build, use `./run.sh --pilot --quality 3 --sony --movie --fps 60 --out Build/SeaFilm`. This is a separate recording from the fourteen sources of B-side.

## Checks

The [file list](index.csv) records every name, duration, resolution, frame count, sample rate, channel count, byte length and SHA-256 digest. All 16 H.264 movies are 1920 × 1080 with 48 kHz stereo AAC. The collection includes the repeated shots in the two highlight edits. Decoding the 27,529 video frames and all seventeen audio streams with FFmpeg’s `-xerror` option completed successfully. Each B-side chapter title, start and end matched the cut list to within a millisecond. B-side measured −21.0 dB mean and −3.9 dB peak using FFmpeg's volume detector. The mainland clip measured −21.3 and −4.8 dB respectively.

## Recreate from a checkout

Use the project directory on a Metal RT Mac with Python 3, Swift, FFmpeg, ffprobe and the libx264 encoder available. Allow several GB in Build. The capture commands use test profiles. They can overwrite earlier recordings of the same name under Build.

```sh
./build.sh
python3 Tools/Stops.py --record
python3 Tools/Stops.py
```

To use the local delivery, give the first Python command `--app "Play/Bottom to Top.app"`. Add one or more source names after `--record` to capture a subset, for example `--record road ferry bells`. The [source table and edit](../../../Tools/Stops.py) give all the available names. The second Python command synthesises the [score](../../../Tools/BSide.swift) and writes **Build/BSide/B-side.mp4**. Use `python3 Tools/Stops.py --score` for only the 48 kHz interleaved float samples in **Build/BSide/Score.f32**. To make the music file from them, run

```sh
ffmpeg -n -f f32le -ar 48000 -ac 2 -i Build/BSide/Score.f32 -metadata title=B-side -metadata artist="Tide FM" -metadata album="Bottom to Top" -b:a 256k -c:a aac -movflags +faststart "Build/BSide/B-side (score).m4a"
```

Encoding timestamps and codec versions can change file hashes on a fresh capture.
