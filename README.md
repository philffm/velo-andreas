# Velo Andreas

**Let's make San Andreas livable: fewer cars, more bikes.**
Cargo bikes, rental bikes and docked bike sharing for GTA San Andreas.
Get on a bike to rent it, get off at a free dock to return it. Forget it, and you pay a fine.

[Deutsche Version](README.de.md)

![Renting a bike in game: rental timer and cost in the HUD, an NPC cyclist with a cargo trike on the sidewalk](docs/screenshots/ingame-rental.jpg)

![The mod running on a MacBook Air](docs/screenshots/macbook-air.jpg)

[Watch the 30 s Short](docs/video/velo-andreas-short.mp4)

> **Status: v2, early.** Works in my tests with GTA San Andreas 1.0 US on macOS (Wine, Apple Silicon).
> Rider poses, bike heights and some station behaviour are not fully tuned yet. Bug reports are welcome.
>
> This repo contains **no game files** and **no third-party mod tools**. You need your own copy of GTA San Andreas.
> Fan-made mod. Not affiliated with or endorsed by Rockstar Games or Take-Two Interactive.

## What is in it

| Folder | What | Replaces |
|---|---|---|
| `models/cargo-longjohn/` | Long John cargo bike with a front box | "Bike" (ID 509, `bike.dff/txd`) |
| `models/cargo-boxy/` | Boxy stainless cargo bike (**textures incomplete**) | "Bike" (ID 509), not together with Long John |
| `models/cargo-trike/` | Cargo trike with a wooden crate | Mountain Bike (ID 510, `mtbike.dff/txd`) |
| `models/rental-bike/` | City e-bike with a front basket | BMX (ID 481, `bmx.dff/txd`) |
| `scripts/velo_andreas.lua` | Bike-sharing script for MoonLoader | – |
| `tools/img_patch.py` | Replaces files in `gta3.img` without Mod Loader | – |
| `docs/` | Screenshots, model previews, macOS notes | – |

## Requirements (get these yourself)

- GTA San Andreas **v1.0 US**
- [Ultimate ASI Loader](https://github.com/ThirteenAG/Ultimate-ASI-Loader) (`dinput8.dll`)
- [SilentPatch SA](https://github.com/CookiePLMonster/SilentPatch) (recommended)
- **MoonLoader** (only for the stations; the models work without it)

## Install

1. **Models.** Replace the files in `gta3.img` with an IMG editor (rebuild the archive), or use the helper:
   ```sh
   python3 tools/img_patch.py "<GTA SA>/models/gta3.img" apply \
     bike.dff=models/cargo-longjohn/bike.dff bike.txd=models/cargo-longjohn/bike.txd \
     mtbike.dff=models/cargo-trike/mtbike.dff mtbike.txd=models/cargo-trike/mtbike.txd \
     bmx.dff=models/rental-bike/bmx.dff bmx.txd=models/rental-bike/bmx.txd
   python3 tools/img_patch.py "<GTA SA>/models/gta3.img" reset     # back to the original
   ```
   On the first run `img_patch.py` saves the original directory table (`gta3.img.dirbackup`) and restores it on every call. Back up `gta3.img` anyway.
2. **`data/vehicles.ide`.** The front wheels are smaller than the originals. Change only the three numbers before the last `-1`:
   - line `509, bike, ...` → `20, 0.51, 0.66`
   - line `510, mtbike, ...` → `0, 0.51, 0.66`
   - line `481, bmx, ...` → `23, 0.54, 0.54`
3. **Script.** Copy `scripts/velo_andreas.lua` to `<GTA SA>/moonloader/`.

## Bike sharing in game

- Stations have bikes on visible docks and a terminal. They are marked on the map.
- **Getting on** rents the bike: **$1** to unlock, then **$1 every 30 s**.
- **Return it** by getting off at a free dock of any station.
- **Fines:** get off and don't return it within **120 s** (warning after 90 s) and you pay **$10**. Bike destroyed or left far away: **$15**.
- **F9** new station at your position (5 docks, across your view direction, so stand on the sidewalk and face the road)
- **F8** move the nearest station here · **F10** delete the nearest station
- Stations are saved in `moonloader/config/leihrad_stationen.txt` (`name;x;y;z;heading;docks`). The four starter stations in Los Santos use **rough guessed coordinates**.
- **Bike-city mode:** a few NPC cyclists and less car traffic. Turn it off with `CITY_MODE = false` at the top of the script. Prices, timers and model IDs are there too.

On a Mac, F-keys may need the `fn` key.

## Languages

English is the default. For German, create or edit `<GTA SA>/moonloader/config/velo_andreas.ini`:

```ini
language=de
```

More languages: add a table to `STRINGS` in `scripts/velo_andreas.lua` (copy the `en` block) and open a pull request.

## Help make San Andreas livable

Where should the next station go? Move or add stations in game (F8/F9), then open an issue or pull request with the line from `moonloader/config/leihrad_stationen.txt`. Translations are welcome too (see Languages).

## Known limitations

- Long John: the front wheel steers, the handlebar stays rigid.
- Cargo trike: physically a two-wheeler (it leans in corners).
- Rider seat and hand positions are estimated.
- Boxy cargo bike: tiny texture file, no collision inside the cabin.
- No bike symbols painted on the roads (a custom ground model would be needed).
- The rental state is not saved in your savegame.

## Run it on a Mac (Apple Silicon)

See [docs/macos.md](docs/macos.md).

## License

[CC0 1.0 Universal](LICENSE): public domain. Use, change, adapt and redistribute the models, script and tools however you like, with no credit required.

Not covered: the screenshots, photo, video and previews show content from GTA San Andreas, which belongs to Rockstar Games / Take-Two Interactive. The vanilla game, MoonLoader, the ASI loader and SilentPatch have their own licenses and are not part of this repo.
