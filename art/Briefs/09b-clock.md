# Bell tower • working hands

The eyes, zigzag wave and horns on the herd look good in Milton Keynes. All six heritage assets are in the game. I have a specific integration request after reviewing the Oxford and Kirkwall clock photos. Only edit art/Submissions/heritage.py with Read and Edit. No other files or commands.

At close LOD 0 only, replace the fixed two hands in the belfry on each face with four separate parts. Names hourF and minuteF for front, hourB and minuteB for back. Use a.part with each pivot at the same corresponding hub on its respective face, about y=14.0 and |z|=4.67 to 4.71. Only the hour or minute beam lives in each part. Both start at 12 o'clock, straight up +Y. Add a modest brass boss on each frontmost hub to the static body. Preserve the face, dashes, extent and palette. Return to the existing body part with a.part('body') after each pair. All coordinates remain absolute in the template as in art/STYLE.md. No changes to distant meshes or the other models. I will rotate the hands to game time and check both faces in the engine.

Keep the feedback brief. No need for long analysis or triangle calculations.
