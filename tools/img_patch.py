#!/usr/bin/env python3
"""Ersetzt Dateien in gta3.img (IMG v2) ohne Mod Loader.

  img_patch.py <gta3.img> reset
  img_patch.py <gta3.img> apply bike.dff=/pfad/bike.dff bike.txd=/pfad/bike.txd ...

Beim ersten Aufruf wird die Original-Verzeichnistabelle + Dateigroesse gesichert
(gta3.img.dirbackup). 'reset' stellt sie wieder her und schneidet angehaengte Daten ab.
Neue Dateien werden am Ende angehaengt, nur der Verzeichniseintrag wird umgebogen.
"""
import os, struct, sys

SECTOR = 2048


def read_dir(f):
    f.seek(0)
    magic, count = struct.unpack("<4sI", f.read(8))
    if magic != b"VER2":
        sys.exit("Kein IMG v2 (VER2) - abgebrochen")
    return count, 8 + count * 32


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    img, cmd, args = sys.argv[1], sys.argv[2], sys.argv[3:]
    bak = img + ".dirbackup"
    with open(img, "r+b") as f:
        count, dirlen = read_dir(f)
        if not os.path.exists(bak):
            f.seek(0)
            head = f.read(dirlen)
            f.seek(0, 2)
            with open(bak, "wb") as b:
                b.write(struct.pack("<Q", f.tell()) + head)
        with open(bak, "rb") as b:
            orig_size = struct.unpack("<Q", b.read(8))[0]
            orig_head = b.read()
        # immer zuerst auf den Originalzustand zuruecksetzen
        f.seek(0)
        f.write(orig_head)
        f.truncate(orig_size)
        if cmd == "reset":
            print("gta3.img auf Original zurueckgesetzt")
            return
        if cmd != "apply":
            sys.exit(__doc__)
        names = {}
        for i in range(count):
            off = 8 + i * 32 + 8
            names[orig_head[off:off + 24].split(b"\0")[0].decode("latin1").lower()] = i
        end = orig_size
        end += (-end) % SECTOR
        for a in args:
            name, path = a.split("=", 1)
            key = name.lower()
            if key not in names:
                sys.exit(f"{name} steht nicht in gta3.img")
            data = open(path, "rb").read()
            sectors = -(-len(data) // SECTOR)
            if sectors > 0xFFFF:
                sys.exit(f"{name} zu gross")
            f.seek(end)
            f.write(data + b"\0" * (sectors * SECTOR - len(data)))
            ent = 8 + names[key] * 32
            f.seek(ent)
            f.write(struct.pack("<IHH", end // SECTOR, sectors, sectors))
            print(f"  {name}: {len(data)} Bytes -> Sektor {end // SECTOR}")
            end += sectors * SECTOR


main()
