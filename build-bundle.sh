#!/usr/bin/env bash
# Build the single-file proton-fsr4-lite bundle.
#
# Contents:
#   - Proton-CachyOS 11.0-20261204-slr (renamed tool, unmodified base)
#   - the AMD FSR 4.1.2 driver DLL (2.4.0.4541, Adrenalin 26.12.1) at files/share/fsr4/amdxcffx64.dll
#   - proton-fsr4-lite.patch: bundled driver + `FSR=full|lite` switch
#
# Usage:
#   ./build-bundle.sh [amdxcffx64.dll | Adrenalin-download.exe]
#
# Without an argument it looks for a driver in .artefacts/ and ~/.local/share/fsr4/.
# Output: .artefacts/proton-fsr4-lite.tar.xz (+ .sha256)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
ART="$ROOT/.artefacts"
BASE_TAG="${BASE_TAG:-cachyos-11.0-20261204-slr}"
BASE_FILE="proton-cachyos-${BASE_TAG#cachyos-}-x86_64.tar.xz"
BASE_URL="https://github.com/CachyOS/proton-cachyos/releases/download/$BASE_TAG"
TOOL="proton-fsr4-lite"
OUT="$ART/proton-fsr4-lite.tar.xz"
WORK="$ART/build"
EXTRACT="$ART/extract"
DRIVER_MD5="75a0e0d5073b10b4661514efdbfe1fd2"

die() { echo "error: $*" >&2; exit 1; }
for t in curl tar xz python3 patch; do command -v "$t" >/dev/null || die "missing $t"; done
mkdir -p "$ART"

# --- 1. driver DLL ----------------------------------------------------------
SRC="${1:-${AMD_DRIVER:-}}"
if [ -z "$SRC" ]; then
    for c in "$ART/amdxcffx64_2.4.0.4541_26121.dll" \
             "$ART/amdxcffx64_4.1.2_original.dll" \
             "$HOME/.local/share/fsr4/amdxcffx64.dll" \
             "$ART/whql-amd-software-adrenalin-edition-26.12.1-win11-c.exe"; do
        [ -f "$c" ] && { SRC="$c"; break; }
    done
fi
[ -n "$SRC" ] && [ -f "$SRC" ] || die "no driver found; pass amdxcffx64.dll or the Adrenalin .exe"
SRC_LOWER="$(printf '%s' "$SRC" | tr '[:upper:]' '[:lower:]')"
case "$SRC_LOWER" in
    *.dll) DLL="$SRC" ;;
    *.exe)
        command -v 7z >/dev/null || die "7z is required to extract the DLL from an Adrenalin package"
        rm -rf "$EXTRACT"
        echo "extracting amdxcffx64.dll from $(basename "$SRC") ..."
        7z x -y -o"$EXTRACT" "$SRC" "Packages/Drivers/Display/*/amdxcffx64.dll" >/dev/null
        DLL="$(find "$EXTRACT/Packages/Drivers/Display" -name amdxcffx64.dll | head -1)"
        [ -n "$DLL" ] || die "amdxcffx64.dll not found inside $SRC"
        ;;
    *) die "unknown driver file: $SRC" ;;
esac
MD5="$(python3 -c 'import hashlib,sys; print(hashlib.md5(open(sys.argv[1],"rb").read()).hexdigest())' "$DLL")"
[ "$MD5" = "$DRIVER_MD5" ] || echo "warning: driver md5 $MD5 is not the known 2.4.0.4541 ($DRIVER_MD5); FSR models expect 4.1.2" >&2

# --- 2. base runtime --------------------------------------------------------
if [ ! -f "$ART/$BASE_FILE" ]; then
    echo "downloading $BASE_FILE ..."
    curl -fsSL --retry 3 -o "$ART/$BASE_FILE" "$BASE_URL/$BASE_FILE"
fi
SHA_FILE="${BASE_FILE%.tar.xz}.sha512sum"
if [ ! -f "$ART/$SHA_FILE" ]; then
    curl -fsSL --retry 3 -o "$ART/$SHA_FILE" "$BASE_URL/$SHA_FILE"
fi
(cd "$ART" && sha512sum -c "$SHA_FILE")

# --- 3. extract, patch, add driver -----------------------------------------
rm -rf "$WORK" "$EXTRACT"
mkdir -p "$WORK"
tar -xf "$ART/$BASE_FILE" -C "$WORK"
SRC_DIR="$WORK/${BASE_FILE%.tar.xz}"
[ -d "$SRC_DIR" ] || SRC_DIR="$(find "$WORK" -mindepth 1 -maxdepth 1 -type d | head -1)"
mv "$SRC_DIR" "$WORK/$TOOL"
TOOL_DIR="$WORK/$TOOL"
patch -p1 -d "$TOOL_DIR" < "$ROOT/proton-fsr4-lite.patch"
mkdir -p "$TOOL_DIR/files/share/fsr4"
cp "$DLL" "$TOOL_DIR/files/share/fsr4/amdxcffx64.dll"
printf '%s %s\n' "$(date +%s)" "$TOOL" > "$TOOL_DIR/version"
python3 - "$TOOL_DIR" "$TOOL" <<'PY'
import os, re, sys
tool_dir, tool = sys.argv[1], sys.argv[2]
p = os.path.join(tool_dir, "compatibilitytool.vdf")
s = open(p).read()
s = re.sub(r'"proton-cachyos[^"]*"(\s*// Internal name)', lambda m: f'"{tool}"{m.group(1)}', s, count=1)
s = re.sub(r'("display_name"\s*)"proton-cachyos[^"]*"', r'\1"Proton FSR4 Lite"', s, count=1)
open(p, "w").write(s)
PY

# --- 4. pack -----------------------------------------------------------------
echo "packing $(basename "$OUT") ..."
tar -cf - -C "$WORK" "$TOOL" | xz -T0 -6 > "$OUT"
if command -v sha256sum >/dev/null; then HASH="$(sha256sum "$OUT" | cut -d' ' -f1)"; else HASH="$(shasum -a 256 "$OUT" | cut -d' ' -f1)"; fi
printf '%s  %s\n' "$HASH" "$(basename "$OUT")" > "$OUT.sha256"
rm -rf "$WORK"
ls -lh "$OUT" "$OUT.sha256"
cat "$OUT.sha256"
