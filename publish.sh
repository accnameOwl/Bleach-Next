#!/usr/bin/env bash
# Publishes the current build into ../Bleach-next_<version>:
#   Bleach Next.dmb, Bleach Next.rsc (and Bleach Next.dyn.rsc if there is one),
#   and the dependencies, docs, interface and config folders.
# Linux/macOS twin of publish.bat.
#
# <version> is server.build_version in CONFIG (dependencies/json/config.json).
#
# An existing folder for the same version is updated in place: files are copied over it and
# nothing is deleted, so a server's saves, logs and keybinds there are kept.
# Publishes what was last compiled: compile first.

set -euo pipefail
cd "$(dirname "$0")"

PROJECT="Bleach Next"
CONFIG="dependencies/json/config.json"
FOLDERS=(dependencies docs interface config)

usage() {
	cat <<'USAGE'
Usage: publish.sh [-h | --help]

Copies the last compiled build into ../Bleach-next_<version>:
  Bleach Next.dmb, Bleach Next.rsc (and Bleach Next.dyn.rsc if there is one),
  and the dependencies, docs, interface and config folders.

<version> is server.build_version in dependencies/json/config.json.

If the folder already exists, files are copied over it and nothing is deleted,
so a server's saves, logs and keybinds there are kept.
Compile first: it publishes whatever was built last.

More: docs/Build tools.md
USAGE
}

case "${1-}" in
	"") ;;
	-h|--help) usage; exit 0 ;;
	*) echo "Unknown option: $1"; echo; usage; exit 1 ;;
esac

# ---------------------------------------------------------------- version
if [[ ! -f $CONFIG ]]; then
	echo "\"$CONFIG\" not found."
	exit 1
fi

# server.build_version, read the same way as publish.bat: one key per line; quotes, spaces,
# tabs and a trailing comma are dropped, so the value can be a number (0.4) or a string ("0.4")
VERSION=$(awk '
	{ line = $0; gsub(/["[:space:]]/, "", line) }
	in_server && line ~ /^build_version:/ {
		v = substr(line, 15); sub(/,$/, "", v); print v; exit
	}
	in_server && line ~ /}/ { in_server = 0; next }
	!in_server && line ~ /^server:/ { in_server = 1 }
' "$CONFIG")

if [[ -z $VERSION ]]; then
	echo "Could not find server.build_version in $CONFIG."
	exit 1
fi

TARGET="../Bleach-next_$VERSION"

# ---------------------------------------------------------------- check
for f in "$PROJECT.dmb" "$PROJECT.rsc"; do
	if [[ ! -f $f ]]; then
		echo "\"$f\" not found: compile first."
		exit 1
	fi
done

if [[ -d $TARGET ]]; then
	echo "Updating $TARGET (version $VERSION): files are replaced, nothing is deleted."
else
	echo "Publishing version $VERSION to $TARGET"
	mkdir -p "$TARGET"
fi

# ---------------------------------------------------------------- copy
for f in "$PROJECT.dmb" "$PROJECT.rsc" "$PROJECT.dyn.rsc"; do
	if [[ -f $f ]]; then
		cp -f "$f" "$TARGET/"
		echo "  $f"
	fi
done

for d in "${FOLDERS[@]}"; do
	if [[ -d $d ]]; then
		mkdir -p "$TARGET/$d"
		cp -Rf "$d/." "$TARGET/$d/"
		echo "  $d/"
	else
		echo "  $d/ not found, skipped"
	fi
done

echo "Done."
