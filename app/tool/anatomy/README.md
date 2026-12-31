# The anatomy figure

This builds the muscles and bones from real anatomy data. `../bodies` uses them for `assets/body/anatomy.glb`, the view of one muscle on the skeleton, and for the muscles of the sculpted man and woman.

## Credit, keep it in the app
Anatomy: BodyParts3D, © The Database Center for Life Science, licensed under CC Attribution 4.0 International. Modified by [open-anatomy-3d](https://github.com/MervinR07/open-anatomy-3d) (CC BY 4.0) and for this app.

The licence allows changes and any use, as long as this credit stays. The app shows it at the end of Learn. Licence page: https://dbarchive.biosciencedbc.jp/en/bodyparts3d/lic.html

## What was changed
Fewer faces, muscles grouped by what an exercise trains, the left side mirrored to the right, bones to move it, shoes, a head whose face muscles were painted by hand on the MakeHuman face (`face.py`), hands with bones and tendons. The latissimus is missing in the data and was shaped by hand. Every part has an inside-out copy (`i_`) that is drawn slightly larger as the ink line, and two shapes to blend in: `ink` (line thickness) and `swell` (the contracted muscle). `skel` is the skeleton shown behind a single muscle. The colour of a point says how open it is to light (red) and how much of it is tendon (green); the texture coordinates follow the fibres. `assets/materials/flesh.fmat` reads both. It is made for showing exercises, not for medical use.

## Build it again
```
npm pack open-anatomy-3d@0.1.0 && tar xf open-anatomy-3d-0.1.0.tgz
npm i @gltf-transform/core @gltf-transform/extensions @gltf-transform/functions meshoptimizer
pip install numpy scipy trimesh shapely networkx fast-simplification rtree embreex
node dec.mjs package/models/anatomy-male.glb
export MH=/path/to/makehuman-files   # see ../bodies
python3 build.py        # trainer.glb
python3 build.py parts  # anat.pkl for ../bodies
```
Then go on in `../bodies`.
