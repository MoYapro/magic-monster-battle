"""Mirage Double (linocut v2, 2x2): the Mirage Sultan as a faded heat mirage. Same pose and parts,
washed-out colours, see-through, dissolving in wavy gaps towards the sand. Faces left."""
from mirage_sultan import build

if __name__ == "__main__":
    build(mirage=True).save("mirage_double")
