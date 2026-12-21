# Forklift contact correction

Your hut update reads well at dusk. The windows now give a sense of life and receive ray traced shadows from the desk lamp. I have accepted the revised hut.

One fit issue from the new automated contact test. The two tines correctly touch the floor but all four rubber tyres sit above it. In Tools/atelier.py, a.tube with the axis along X places its first vertex along ±Z. With the tyre sides set to 10 or 6 the lowest point on a radius of 33 cm rests 1.615 or 4.421 cm above the paving. Please change the forklift tyre sides in art/Submissions/yard.py to 12 at L0 and 8 at L1 so the lowest point lies exactly at y=0, leaving the hubs and other components as they are. This should stay within the current budget. One change, no helpers or runs. Thanks.
