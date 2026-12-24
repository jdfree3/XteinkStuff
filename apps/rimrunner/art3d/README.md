# Rim Runner 3D art

Blender models written as Python, rendered and inked to one bit pictures. Needs
`pip install bpy OpenEXR opencv-python-headless numpy`. Run from this folder, one job at a time (the
steps share working files). About 25 minutes on two cores:

```bash
for h in 1 2 3; do python3 layers.py $h; done   # hull and module layers, lay/hull*.pkl
python3 farm.py enemy; python3 farm.py mod       # enemies and module close ups, out/
python3 locales.py                               # places (or name some: python3 locales.py town cantina)
python3 pack.py                                  # writes app/data/artNN.txt and app/src/artidx.lua
python3 blend.py                                 # optional: every model in Rim Runner models.blend
```

| file | what |
|---|---|
| `lib.py` | shapes and materials (white, mid, dark, black, glow) |
| `models.py` | hulls, the 12 modules at 3 marks, close ups, enemies |
| `locales.py` | ports and scenes; `SH_U, SH_V, SH_Z` is where the player's ship stands |
| `people.py` | every portrait part as a 3D bust, with its own inking. The game uses the hatched ink (`grey=False`); three tones is `grey=True`. `strands` draws the hair of the beards |
| `ptlayers.py` | (`only=beard` redoes one kind of part) renders each part on each of the six faces at six sizes and cuts it into a layer and its shadow (`out/pt_*.pkl` hatched, `out/ptg_*.pkl` three tones) |
| `ptstack.py` | stacks layers like `app/src/portrait.lua`; says what lies over what; `tests/portest.py` compares the two |
| `ptpack.py` | writes `app/data/porNN.txt` and `app/src/portidx.lua` |
| `pttest.py` | quick sheet of a few whole busts while changing a model |
| `shoot.py` | the camera: orthographic, 32 degrees round, 20 up |
| `ink.py` | render to ink: tone picks white, light hatch, heavy hatch or black, the face angle picks the hatch direction |
| `layers.py` | one slot at a time: a shadow layer and a body layer against the bare hull |
| `locsheet.py`, `sheet.py`, `laycmp.py` | contact sheets for looking at the result |

`out/` and `lay/` are working files and are not committed.
