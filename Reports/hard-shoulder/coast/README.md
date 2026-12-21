# The small light

The B855 now ends in a gravel turning area. Walk up to the shelf between the low walls and sign with E or Cross. The Wick transmission is a separate job. Signing works even on a free drive straight from the pub.

Try two short presses of B or L1 roughly a second apart. Stop the car within 26 metres or stand by the rubber horn at the book. If you've already signed, the first press puts the book away. The lamp goes dark for a few seconds. Listen for the passengers you got home, in the order you took them. The answer depends on this road book. Nobody gets a lift just by playing the scene. The sixth passenger, Mags, is only available after a broadcast.

## What the checks do

* [Five lifts](home-reel.txt) follows a new journey from Cornwall at 60 simulation ticks a second. The driver boards the original car, takes Maz, Kit, Sal, Ray and Joss to their stops, saves and reloads twice, calls from the car, gets out and signs. The 5,110 frames are selected at original speed. The last sequence from 56.92 seconds onward is continuous. Encoding speed is independent of display performance.
* [Controller and keyboard](home.txt) uses deliberately arranged starting positions and simulated pad buttons. It checks the four-person reply, the empty book, the horn beside the shelf, interruption, the choice of sign-off and the return to free roam.
* [Camera manifest](cameras.csv) fixes the same nine views on both builds. [Five pairs](matched.csv) include [the parking area](02-parking.jpg), [the instructions](04-book.jpg), [the back of the post](05-back.jpg), [the working light](07-night.jpg) and [the view north](09-north.jpg). The earlier build had no lamp. Both sides of each comparison use the same camera, hour, game clock, rain and road wetness.
* The gameplay tests exercise all six replies, older saves near new wall positions and the route back from Tide FM. They also cover vehicles parked in the path of Vane’s transporter on a repeat of *Double parked*. Accepting the work clears only vehicles in the swept path. Abandoning it restores the pre-job fleet.

## Reproduce on a Mac with Metal ray tracing

Run from the repository after the Mac build. The verification commands use separate road books in the output folders. The movie command also needs FFmpeg with libx264 and AAC.

```sh
game="./Build/Hard Shoulder FM.app/Contents/MacOS/HardShoulderFM"
"$game" --home --quality 3 --out Build/CheckBook
"$game" --headland --quality 3 --match-views --out Build/CheckViews
"$game" --verify keepers --quality 3 --trace --phases --out Build/CheckLifts
"$game" --clip --home --fps 60 --quality 3 --out Build/LiftFilm
./jobs.sh --replays
```
