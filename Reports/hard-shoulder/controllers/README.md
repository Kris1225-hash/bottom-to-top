# Controller transitions

[Before](before.txt) and [after](after.txt) are sessions driven with simulated DualSense input through the Mac app. The first run was after the per-control interlock and exposed 15 more failures. The second adds HUD and frame timing switches, the in-game tester and both DualSense winch prompts. Reproduce with `--pad-edges --out Build/PadEdges`. The separate `./test-pad.sh` checks the router without a window.

The worn-pad test deliberately leaves one axis a little off centre as pages change. The vehicle, menu, relay and result-card tests use 13 frames between taps. These simulated regressions are separate from the earlier [physical DualSense check](../../controls/dualsense.txt).
