# The sculpted man and woman

`assets/body/man.glb`, `woman.glb`, their `_far` copies (for the gym and the pale start pose) and `muscles.png` are made here.

## Where the shapes come from
- **Bodies, faces and joints:** the base mesh, shape targets and joint weights of [MakeHuman](https://github.com/makehumancommunity/makehuman). These files are released under CC0 1.0, so no credit is needed. It is still given here.
- **Muscle borders and muscle relief:** BodyParts3D, © The Database Center for Life Science, CC BY 4.0, adapted by open-anatomy-3d. This credit must stay in the app, see `../anatomy/README.md`.
- **Clothes, shoes, hair, brows, colours, shading:** made in `dress.py`. The bodies only exist dressed: the man in a tank top and shorts, the woman in a tank top and long leggings. Skin under the clothes is left out of the files.

## How it works
1. `sculpt.py` shapes a body, sets its size and lays the anatomy inside it.
2. `muscle.py` looks inwards from every point of the skin: the first muscle it meets gives the muscle map, and its depth gives the relief. It runs on the man; both bodies share one mesh, so the result fits both.
3. `dress.py` adds the relief, clothes, shoes, hair and eyes, and bakes soft shadow into the colours. The skin under the clothes is left out. The colour of a point holds the square root of its colour in red, green and blue. Its alpha says what it is made of: 1 skin, .8 cloth, .6 shoe, .4 hair, .2 eye. `assets/materials/person.fmat` reads both.
4. `pack.py` writes the files. It also prints the lengths for `_sizes` in `lib/three/figure.dart`; copy them there after a change.
5. `slim.py` reduces the figure from `../anatomy` to `anatomy.glb`, the single-muscle view on the skeleton.

In `muscles.png`, red is the number of the muscle in `Body._order` and green is how surely the point belongs to it.

## Build it again
Put `base.obj`, `default.mhskel`, `default_weights.mhw` and `targets.npz` from MakeHuman 1.3 in a folder and name it in `MH`.
```
pip install numpy scipy trimesh embreex fast-simplification pillow
(cd ../anatomy && python3 build.py parts && python3 build.py)   # anat.pkl and trainer.glb, copy both here
export MH=/path/to/makehuman-files
python3 muscle.py && python3 dress.py m && python3 dress.py f && python3 pack.py
python3 slim.py trainer.glb ../../assets/body/anatomy.glb
```
