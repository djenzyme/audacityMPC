#!/bin/bash
# build-audacity.sh <output folder>: builds this repository's Audacity for 64-bit ARM, without its online
# parts (cloud storage, update check, usage statistics, crash reports). Needs Qt and the packages from
# buildscripts/ci/linux/setup.sh. Output: bin/ and share/, to go over the official release's.
set -euo pipefail
OUT="$(realpath -m "$1")"; SRC="$(cd "$(dirname "$0")/../.." && pwd)"
# changes to the Muse framework, which is a separate repository
git -C "$SRC/muse" apply "$SRC/mpc/patches/muse.patch"
source "$HOME/build_tools/environment.sh"
cmake -S "$SRC" -B "$SRC/build.mpc" -GNinja -DCMAKE_BUILD_TYPE=Release \
	-DAU4_BUILD_MODE=release -DAU4_BUILD_CONFIGURATION=app-portable \
	-DMUSE_APP_INSTALL_SUFFIX=4portable -DCMAKE_INSTALL_PREFIX="$SRC/install.mpc" -DCMAKE_BUILD_NUMBER=1 \
	-DCMAKE_SKIP_RPATH=ON -DMUSE_ENABLE_UNIT_TESTS=OFF \
	-DAU_BUILD_CLOUD_AUDIOCOM=OFF -DAU_BUILD_USAGEINFO_MODULE=OFF -DMUSE_MODULE_UPDATE=OFF \
	-DMUSE_MODULE_DIAGNOSTICS_CRASHPAD_CLIENT=OFF
cmake --build "$SRC/build.mpc" -j "$(nproc)"
cmake --install "$SRC/build.mpc" --strip
D="$SRC/install.mpc"; [ -f "$SRC/build.mpc/PREFIX.txt" ] && D="$(head -1 "$SRC/build.mpc/PREFIX.txt")"
[ -x "$D/bin/audacity4portable" ] || { echo "no program in $D"; find "$D" -maxdepth 2; exit 1; }
rm -rf "$OUT"; mkdir -p "$OUT"; cp -r "$D/bin" "$D/share" "$OUT/"
ls -la "$OUT/bin"
