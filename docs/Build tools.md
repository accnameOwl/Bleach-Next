# Build tools

Two scripts in the project root handle the build files that aren't code. Each comes in two versions that do the same thing: a `.bat` for Windows and a `.sh` for Linux and macOS.

| Script | What it does |
|---|---|
| `generate_dme.bat` / `generate_dme.sh` | Writes `Bleach Next.dme` from the files in the project |
| `publish.bat` / `publish.sh` | Copies the compiled build into `../Bleach-next_<version>` |

All of them run from anywhere (they work in the folder they're in) and print their usage with `-h` or `--help` (the `.bat` files also take `/?`).
Any other argument prints the usage and exits with code 1.

On Windows, double-click the `.bat` files or run them from `cmd`. On Linux or macOS, run the `.sh` files:

```
./generate_dme.sh
./publish.sh
```

The `.sh` files need bash 4 or newer. macOS ships bash 3.2, so install a newer bash there (`brew install bash`) and run them with it.
The `.bat` files also work on Linux through Wine (`wine cmd /c generate_dme.bat`), but much more slowly.

**Keep the two versions in step.** `EXCLUDE` (in both generators) and `CONFIG` and `FOLDERS` (in both publish scripts) are set separately in each file. Change one, change the other.

---

## generate_dme.bat / generate_dme.sh

`Bleach Next.dme` is not in git (see `.gitignore`). It's generated from the project's files, so it can't go stale or conflict between branches.

**Run it:**
- once after cloning, before opening or compiling the project
- after adding, moving or deleting a `.dm`, `.dmm` or `.dmf` file
- after adding or removing a folder with icons in it

### What it writes

The same format Dream Maker writes. Both versions write the same file, byte for byte:

```
// DM Environment file for DM_PROJECT.dme.
...
// BEGIN_FILE_DIR
#define FILE_DIR .
#define FILE_DIR "assets"
...
// END_FILE_DIR

// BEGIN_PREFERENCES
#define DEBUG
// END_PREFERENCES

// BEGIN_INCLUDE
#include "Bleach Next.dm"
#include "_defines\_define.dm"
...
// END_INCLUDE
```

- **FILE_DIR**: `.` first, then every folder that holds a `.dmi`, `.png` or `.svg` file, and every folder above one (so `assets` is listed even though its images are all in subfolders). Paths use `/`.
- **INCLUDE**: every `.dm`, `.dmf` and `.dmm` file, except the paths in `EXCLUDE`. Paths use `\`.
- **Order**: folder by folder, a folder's files come before its subfolders. Names are compared lowercase, character by character, and a name comes before longer names that start with it. For example `_world init.dm` comes before `actor.dm`, and `Item.dm` sits between `hud_buttons.dm` and `json_data.dm`.
- **Preferences**: always `#define DEBUG`.
- Line endings are CRLF, like Dream Maker's.

### Leaving files out

Files that exist but must not be compiled are listed in `EXCLUDE` at the top of both scripts. Paths are relative to the project folder, and folders end with a slash: `\` in the `.bat`, `/` in the `.sh`.

```bat
set EXCLUDE=".git\" ".vscode\" "unit test\" "code\global\auctioneer.dm" "code\core\vfx\displacement.dm" ...
```

```bash
EXCLUDE=(".git/" ".vscode/" "unit test/" "code/global/auctioneer.dm" "code/core/vfx/displacement.dm" ...)
```

Currently excluded:

| Path | Why |
|---|---|
| `.git\`, `.vscode\` | not part of the project |
| `unit test\` | test files, not part of the game |
| `code\global\auctioneer.dm` | replaced by `auctionhouse.dm` |
| `code\core\vfx\displacement.dm`, `haze.dm`, `shake.dm`, `shockwave.dm`, `vfx.dm` | work in progress, not built yet |

When one of these is ready to be compiled, remove it from `EXCLUDE` in both scripts and run one of them again.
New files need no change: they are picked up on the next run.

---

## publish.bat / publish.sh

Copies the last compiled build into a folder next to the project, named after the game's version:

```
../Bleach-next_<version>/
├── Bleach Next.dmb
├── Bleach Next.rsc
├── Bleach Next.dyn.rsc    (if there is one)
├── config/
├── dependencies/
├── docs/
└── interface/
```

**Compile first.** It publishes whatever `.dmb` and `.rsc` were built last, and stops if either is missing.

### The version

`<version>` is `server.build_version` in `dependencies/json/config.json`:

```json
{
	"server":{
		"status":"",
		"build_version":0.1
	},
	...
}
```

This publishes to `../Bleach-next_0.1`. To publish a new version, change `build_version` and compile.

- The value can be a number (`0.1`) or a string (`"0.1-beta"`).
- Only `build_version` inside `"server"` counts; a key with the same name in another section is ignored.
- The script reads `config.json` line by line, as it's written now: one key per line. If `build_version` is missing, the script stops instead of guessing.
- To read the version from a different file, change `CONFIG` at the top of both scripts.

### Publishing the same version again

If `../Bleach-next_<version>` already exists, files are copied over it and **nothing is deleted**.
A server run from a published folder writes `saves/`, `log/` and players' keybinds there, and those are kept.

The other side of that: a file removed from the project (from `dependencies/`, for instance) stays in an existing publish folder until it's deleted by hand.

### Things to keep in mind

- `config/` is copied whole. It holds the default `keybinds.json`, but the game saves each player's keybinds as `config/<key>/keybinds.json`: any of those in the project folder are published too.
- `dependencies/` is copied whole too, including any data files the game doesn't use.
