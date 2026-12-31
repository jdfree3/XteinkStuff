# App icon style

Every app icon uses one visual style: thin, even line art in the manner of the reader's own desktop
icons, with no border and no fine detail. The launcher draws the rounded tile border and the label,
so the icon image is only the artwork inside the tile. (Dec 2026, designed with Josh from photos of
the X4 Pro app drawer; see device-notes.md, "Icons", for how the image is packed.)

## Ready made icons

`assets/icons/<app_id>.png` holds a finished icon for each app, and `assets/icons/svg/<app_id>.svg`
its source. **When you build or change an app, copy its icon into the project** (and bump the
version, since the icon changes the package):

```bash
cp assets/icons/<app_id>.png PROJECT/app/icon.png
```

| app_id | subject |
|---|---|
| `godfreegazette` | newspaper: frame, masthead rule, picture block, text lines |
| `wordoftheday` | serif style W with a rule under it and three short rays above |
| `gridsudoku` | 3 x 3 grid with the centre cell solid |
| `gridchess` | knight facing left on a stepped base |
| `recipebook` | open book with a fork on the left page and a spoon on the right |
| `topple` | standing domino with a face, a leaning one, a fallen one, on a ground line |
| `rimrunner` | solid sheriff star with a white cutout ship pointing up and a round topped flame that splits the star's lower legs |
| `nytgames` | 2 x 2 tiles: solid, empty, four dots, diagonal strokes |
| `marginalia` | serif M with a plain rule well below it |

Not covered: `ledprobe` (a probe, not a real app) and the Xteink Store icon (firmware).
Apps still carrying an older icon are flagged by the build until they are switched.

## The rules

1. **Artwork only.** No border, frame, plate or background. Black on white; the file is pure 1 bit.
2. **96 x 96 pixels, 1 bit.** Draw on a 64 x 64 SVG viewBox (scale 1.5 to 96).
3. **One stroke weight: 2.4 units** (about 3.6 px), round caps and round joins, no hairlines. Thin
   lines vanish when the screen dithers; a 1 px detail is never worth keeping.
4. **Solid areas are allowed and welcome as a second weight** (a filled belly, a filled tile, a dot), and so are white cutouts from a solid shape (Rim Runner's ship). Keep at least 2.4 units of black around a cutout.
   No grey, no gradients, no dithering in the artwork; shading is solid black or angled strokes.
5. **Keep the art inside units 6 to 58** (pixels 9 to 87) and centred. Nothing touches the edge:
   the launcher clips the corners and draws its own border there.
6. **Three or four elements at most.** Outline, one inner idea, one accent. If it needs more, drop
   detail rather than shrink it.
7. **Similar visual size.** Wide subjects (ships, rows of dominoes) and tall ones (knight) should
   both fill about the same area as a square subject like the grid, so the drawer looks even.
8. **Draw with strokes, not font glyphs.** Text in an icon (W, M, digits) has a different weight
   from the line art. Build letters from paths. Use a serif feel for letterforms.
9. **Subject over initials.** Prefer a small picture of what the app is over its letters. Letters
   are fine only for a literary brand (Word of the Day, Marginalia).
10. **Rim Runner rule still applies:** any hatching is at an angle, never vertical or horizontal.
11. **No emojis, no dashes in any text drawn in the icon** (and avoid text altogether).

## Making a new icon

1. Copy `assets/icons/svg/gridsudoku.svg` to `assets/icons/svg/<app_id>.svg` as a starting point
   (it shows the header: `viewBox="0 0 64 64"`, `fill="none" stroke="#000" stroke-width="2.4"`
   with round caps and joins). Draw the paths. Solid areas use `fill="#000"`.
2. Render: `python3 tools/make_icons.py <app_id>` (needs rsvg-convert, inkscape or cairosvg).
3. Check: `python3 tools/check_icon.py assets/icons/<app_id>.png --sheet /tmp/sheet.png`
4. Look at the contact sheet. The top row is 3x; the bottom row is the real size 1 bit icon. Fix
   anything that reads badly at real size, not just at 3x.
5. Copy to `PROJECT/app/icon.png`, build, and show the icon in the preview PNG.
6. Add the row to the table above and to `docs/apps.md`.

## Validating conformance

Run these for every app you build or change. The build runs the first one automatically and prints a
warning when it fails.

```bash
python3 tools/check_icon.py PROJECT            # checks PROJECT/app/icon.png
python3 tools/check_icon.py --all              # checks every icon in assets/icons
python3 tools/check_icon.py PROJECT --sheet /tmp/icon_sheet.png
```

`check_icon.py` fails an icon that:

* is not 96 x 96 or has grey pixels (not 1 bit);
* has ink within 4 px of the edge (a border or art that touches the edge);
* has art outside pixels 6 to 89, or off centre by more than 7 px;
* covers less than 6% or more than 42% of the image (empty or heavy);
* has more than 8% of its ink thinner than 3 px (hairlines);
* has stray specks under 8 px.

The script cannot judge the look, so also go through this checklist by eye on the contact sheet:

- [ ] The subject is recognisable at real size (the bottom row), not only at 3x.
- [ ] One stroke weight throughout, solid areas used deliberately.
- [ ] No border, no frame, no background shape, no text drawn from a font.
- [ ] Three or four elements, nothing cluttered, no two parts touching by accident.
- [ ] About the same visual size and weight as the other icons in `assets/icons`.
- [ ] Any hatching is angled.

A mockup of the drawer with the new icon beside the existing ones is worth making when the look is in
doubt: tiles are about 90 px with a 1.5 px rounded border, three to a row, labels cut to about nine
characters.
