# Running it on macOS (Apple Silicon)

How this was set up and tested: GTA San Andreas **1.0 US** in a [Sikarugir](https://github.com/Sikarugir-App/Sikarugir) wrapper (engine `WineCX21.2.0 32-Bit`, wine 6.0.2).

1. Create a wrapper with Sikarugir Creator and copy the game folder to `C:\GTA San Andreas` inside it.
2. **Start the game from its folder.** The wrapper's `start.exe "C:\...\gta_sa.exe"` runs it from another working directory and the game exits silently. Use a `run.bat` next to the exe:
   ```bat
   @echo off
   cd /d "C:\GTA San Andreas"
   gta_sa.exe
   ```
   and point the wrapper's "Windows app" field at `"C:\GTA San Andreas\run.bat"`.
3. **Turn off esync/msync.** With this old Wine, `WINEESYNC=1` and `WINEMSYNC=1` (set in the wrapper's `Info.plist`) crash the game at startup. Remove both keys.
4. **Old settings file.** An old `gta_sa.set` from another version can make the game exit at startup. Move it aside and let the game create a new one.
5. **ASI loader.** Put `dinput8.dll` in the game folder and start Wine with `WINEDLLOVERRIDES="dinput8=n,b"`.
6. **Mod Loader did not load** in this setup (no log, no config). That is why this mod replaces models directly in `gta3.img` with `tools/img_patch.py`.
7. Double-clicking the wrapper app did not start the game in my tests; starting it from a shell script with the wrapper's own `wine32on64` did:
   ```sh
   W="$HOME/Applications/Sikarugir/<Wrapper>.app/Contents/SharedSupport"
   export WINEPREFIX="$W/prefix" WINEDLLOVERRIDES="dinput8=n,b"
   cd "$W/prefix/drive_c/GTA San Andreas" && "$W/wine/bin/wine" 'C:\GTA San Andreas\gta_sa.exe'
   ```
