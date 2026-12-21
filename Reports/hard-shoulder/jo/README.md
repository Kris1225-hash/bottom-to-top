# Jo's new kit

The first image in each pair uses the model from the previous checkpoint, the second uses the storm shell. The player mesh grew from 1,729 to 3,907 triangles. It keeps its thirteen joints, separate close face, running shoes and articulated grip. The four other walker meshes share the pack and keep their original budgets. The [camera check](matched.csv) compares 1920 × 1080 Metal RT renders at the same hour, rain, animation clock, lens, eye and target.

![Three-quarter view of Jo before and after](courier.jpg)

![Jo from behind before and after](rucksack.jpg)

Use `--lookbook --only courier,rucksack,characters --quality 3` in each executable and compare those two folders with `Tools/Compare.swift`. The full test suite also exercises getting into vehicles, sitting, walking, running and cycling.
