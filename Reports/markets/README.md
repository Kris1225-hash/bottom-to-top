# Flip Side

In the packaged game start at Finn's desk. Use the shoulder buttons or D-pad to choose the [marked record](01-choice.jpg). See the [entrance](03-doors.jpg), [cue sheet](11-drop1.jpg), [evening exit](16-arch.jpg), [pursuit](18-tail.jpg) and [payment](22-paid.jpg).

The automated run begins on the pavement with the specified car parked nearby. Walking and driving use gameplay inputs. The DualSense button stream and disconnect are simulated. The original hardware test is in [controls](../controls/dualsense.txt). The retry case spoils a record, accepts the retry and checks it has the same sleeve. All three runs disconnect at the turntable, reconnect, play the first cue, save and resume with the arm still moving. Recorded car condition is compared before and after leaving it. The patrol overlap measurement follows collision resolution.

| Route | Preset at 1920 × 1080 | Rendered steps | Mean GPU | 99th percentile GPU | End condition |
| --- | --- | ---: | ---: | ---: | ---: |
| [A30, Midge, retry](acetate-retry.txt) | Touring | 6,171 | 0.946 ms | 1.271 ms | 85% |
| [B3274, Marten, night](lanes-rt.txt) | Metal RT | 6,880 | 3.030 ms | 5.924 ms | 86% |
| [B3274, Midge, rain](midge-rt.txt) | Metal RT | 6,035 | 2.167 ms | 3.349 ms | 94% |

These are offscreen measurements on the M5 Pro. The test waits on each command buffer. First use and tile uploads are included. In particular, the night run has a 79.080 ms GPU outlier. The separate window benchmark measures presentation pacing. All jobs paid £2,200 and unlocked the radio station. [Suite results](suite.txt) and [matching cameras](stock.txt).

The local clip in `Preview/FlipSide` uses 2,719 rendered frames with edits between the chase and the lock-up. H.264, 60 fps, stereo AAC, 48 kHz.
