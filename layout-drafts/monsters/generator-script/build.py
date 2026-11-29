"""Render every linocut monster into the monsters folder and rebuild 00_all_monsters.png.

Usage: python3 build.py
Each monster script writes ../<id>.svg and ../<id>.png. The overview shows each monster
at 300 px per grid cell and at 128 px per grid cell (tile size) on the dark UI colour.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).parent
OUT = HERE.parent
MONSTERS = ["skeleton", "banshee", "goblin", "cave_spider", "shadow_panther", "fire_elemental",
            "troll", "treant", "bog_shambler", "bone_caller", "cursed_knight", "fallen_paladin",
            "frost_mage", "grove_tender", "scorpion", "shield_ogre", "stone_giant", "war_drummer",
            "witch", "wraith_blade", "cat", "flying_cat", "unicorn", "sleeping_unicorn",
            "mirage_sultan", "mirage_double", "pale_thane", "thorn_stag", "plague_toad", "tadpole",
            "toll_king", "crag_arbalester"]
BG = "#1b120d"
CELL, TILE = 300, 128


def render(monster):
    subprocess.run([sys.executable, str(HERE / f"{monster}.py")], cwd=HERE, check=True)


def grid_cells(png):
    """Grid size (cols, rows) from the canvas: 512 px per cell."""
    size = subprocess.run(["magick", "identify", "-format", "%w %h", png], capture_output=True,
                          text=True, check=True).stdout.split()
    return int(size[0]) // 512, int(size[1]) // 512


def card(monster, out):
    """A label, the big version and the tile-size version, stacked on a fixed-height card."""
    png = str(OUT / f"{monster}.png")
    cols, rows = grid_cells(png)
    big = CELL // cols  # wide monsters are scaled down to fit the card width
    subprocess.run([
        "magick",
        "(", png, "-resize", f"{big * cols}x{big * rows}", "-background", BG, "-gravity", "south",
        "-extent", f"{CELL}x{CELL * 2}", ")",
        "(", png, "-resize", f"{TILE * cols}x{TILE * rows}", "-background", BG, "-gravity", "south",
        "-extent", f"{CELL}x{TILE * 2 + 16}", ")",
        "-append", "-background", BG, "-fill", "#e8d3a8", "-font", "DejaVu-Serif", "-pointsize", "22",
        "-gravity", "north", "-splice", "0x40", "-annotate", "+0+8", monster.replace("_", " "),
        "-bordercolor", "#0b0705", "-border", "5", str(out),
    ], check=True)


SCREEN_W, SCREEN_H = 5120, 2160
LABEL_H = 56


def cols_of(monster):
    return grid_cells(str(OUT / f"{monster}.png"))[0]


def screen_slot(monster, cell, row_h, out):
    """One monster at `cell` px per grid cell, standing on its name at the bottom of a slot."""
    png = str(OUT / f"{monster}.png")
    cols, rows = grid_cells(png)
    subprocess.run([
        "magick", png, "-resize", f"{cell * cols}x{cell * rows}",
        "-background", BG, "-gravity", "south", "-extent", f"{cell * cols}x{row_h - LABEL_H}",
        "-fill", "#e8d3a8", "-font", "DejaVu-Serif", "-pointsize", "30",
        "-gravity", "south", "-splice", f"0x{LABEL_H}", "-annotate", "+0+10", monster.replace("_", " "),
        str(out),
    ], check=True)


def split_rows(monsters, n):
    """Consecutive rows of about equal width (in grid columns), small monsters first, wide ones last."""
    order = sorted(monsters, key=cols_of)
    total, rows, acc = sum(cols_of(m) for m in order), [[]], 0
    for m in order:
        if acc >= total * len(rows) / n and len(rows) < n:
            rows.append([])
        rows[-1].append(m)
        acc += cols_of(m)
    return rows


def screen_layout():
    """The row split and cell size that show every monster the largest at one shared scale."""
    best = None
    for n in range(2, 6):
        rows = split_rows(MONSTERS, n)
        widest = max(sum(cols_of(m) for m in row) for row in rows)
        cell = min((SCREEN_H // n - LABEL_H) // 2, SCREEN_W // widest)
        if best is None or cell > best[1]:
            best = (rows, cell)
    return best


def screen_overview(tmp):
    """All monsters at the same scale on one 5120x2160 image (the size of the main monitor)."""
    rows, cell = screen_layout()
    row_h = SCREEN_H // len(rows)
    out = []
    for r, row in enumerate(rows):
        slots = []
        for i, monster in enumerate(row):
            slots.append(str(Path(tmp) / f"s{r}_{i:02d}.png"))
            screen_slot(monster, cell, row_h, slots[-1])
        out.append(str(Path(tmp) / f"row{r}.png"))
        subprocess.run(["magick", *slots, "+append", "-background", BG, "-gravity", "center",
                        "-extent", f"{SCREEN_W}x{row_h}", out[-1]], check=True)
    subprocess.run(["magick", *out, "-append", "-background", BG, "-gravity", "north", "-extent",
                    f"{SCREEN_W}x{SCREEN_H}", "+repage", str(OUT / f"00_all_monsters_{SCREEN_W}x{SCREEN_H}.png")],
                   check=True)


def main():
    OUT.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        cards = []
        for i, monster in enumerate(MONSTERS):
            render(monster)
            cards.append(str(Path(tmp) / f"{i:02d}.png"))
            card(monster, cards[-1])
        subprocess.run(["magick", "montage", *cards, "-tile", "8x4", "-geometry", "+0+0",
                        "-background", "#0b0705", str(OUT / "00_all_monsters.png")], check=True)
        screen_overview(tmp)


if __name__ == "__main__":
    main()
