#!/bin/bash
# build.sh <output folder> <our Audacity build>: makes Launchers/Audacity/ for the MPC. Run on 64-bit ARM Linux with docker.
#
# Our Audacity build (build-audacity.sh) goes over the official ARM64 release of the same version, which
# brings the matching Qt and other libraries. It needs desktop libraries the MPC does not have, so it is
# packed together with the few parts of Ubuntu 24.04 it needs (same glibc as the MPC:
# 2.39), including the display server and the graphics driver.
set -euo pipefail
OUT="$1"; BUILD="$2"; MPC="$(cd "$(dirname "$0")/.." && pwd)"
AU_VERSION=4.0.2
AU_SHA256=88b1e16dd40a5b7d36bec5789b03f66bda34a7b964e19f338951bf6034d9db9c
AU_URL=https://github.com/audacity/audacity/releases/download/Audacity-$AU_VERSION/audacity-linux-$AU_VERSION-aarch64.AppImage
W="$(mktemp -d)"
mkdir -p "$OUT/Launchers/Audacity"

curl -fsSL --retry 3 -o "$W/audacity.AppImage" "$AU_URL"
echo "$AU_SHA256  $W/audacity.AppImage" | sha256sum -c
chmod +x "$W/audacity.AppImage"
(cd "$W" && ./audacity.AppImage --appimage-extract > /dev/null)
cp -r "$BUILD/bin" "$BUILD/share" "$W/squashfs-root/"
rm -f "$W/squashfs-root/bin/crashpad_handler"

cat > "$W/Dockerfile" <<'EOF'
FROM public.ecr.aws/docker/library/ubuntu:24.04 AS helper
RUN apt-get update && apt-get install -y --no-install-recommends gcc libc6-dev libasound2-dev libx11-dev libxtst-dev libcairo2-dev
COPY mpc-exit-button.c mpc-touch.c mpc-inputs.c /
RUN gcc -O2 -Wall -o /mpc-exit-button /mpc-exit-button.c -lasound \
 && gcc -O2 -Wall -o /mpc-touch /mpc-touch.c -lX11 -lXtst -lcairo -lm \
 && gcc -O2 -Wall -o /mpc-inputs /mpc-inputs.c -lasound -lm

FROM public.ecr.aws/docker/library/ubuntu:24.04
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      weston xwayland openbox libxtst6 libcairo2 libseat1 libgl1 libglx0 libopengl0 libegl1 libgles2 libegl-mesa0 libglx-mesa0 libgl1-mesa-dri libgbm1 \
      libx11-6 libx11-xcb1 libxcb1 libsm6 libice6 libasound2t64 libasound2-data alsa-utils \
      libglib2.0-0t64 libdbus-1-3 libfontconfig1 fontconfig-config fonts-dejavu-core libnss3 libgpg-error0 \
      libwayland-client0 libwayland-egl1 libwayland-cursor0 xkb-data libinput-bin procps libssl3t64 ca-certificates \
 && dpkg-query -W -f '${Package} ${Version}\n' > /opt/ubuntu-packages.txt \
 && rm -rf /var/lib/apt /var/cache /usr/share/man /usr/share/locale /usr/share/i18n /usr/share/info \
 && find /usr/share/doc -type f ! -name copyright -delete
COPY squashfs-root /opt/audacity
COPY --from=helper /mpc-exit-button /mpc-touch /mpc-inputs /opt/mpc/
COPY session VERSION openbox.xml /opt/mpc/
# no internet here: fail at once instead of waiting for a name server (update check at start)
RUN sed -i 's/^hosts:.*/hosts: files/' /etc/nsswitch.conf
# session relies on this setting; stop if a weston update drops it
RUN grep -rlq WESTON_FORCE_RENDERER /usr/lib/aarch64-linux-gnu/libweston-*
# no GTK here: Audacity then uses Qt's own file dialogs, which follow the screen scale
RUN rm -rf /opt/audacity/plugins/platformthemes && chmod -R a+rX /opt/audacity && chmod 755 /opt/mpc/* \
 && mkdir -p /Drive
EOF
cp "$MPC/mpc-exit-button.c" "$MPC/mpc-touch.c" "$MPC/mpc-inputs.c" "$MPC/rootfs/session" "$MPC/rootfs/openbox.xml" "$MPC/VERSION" "$W/"
docker build -t audacity-mpc "$W"

echo "== libraries missing inside the bundled system"
docker run --rm audacity-mpc bash -c '
	export LD_LIBRARY_PATH=/opt/audacity/lib:/opt/audacity/fallback/libjack.so.0:/opt/audacity/fallback/libnss3.so; bad=0
	for f in /opt/audacity/bin/audacity4portable /opt/audacity/plugins/platforms/libqxcb.so \
	         /opt/audacity/plugins/xcbglintegrations/*.so /opt/mpc/mpc-exit-button /opt/mpc/mpc-touch /opt/mpc/mpc-inputs; do
		m=$(ldd $f 2>&1 | grep "not found") && { echo "$f: $m"; bad=1; }
	done; exit $bad'

c=$(docker create audacity-mpc /bin/true)
docker export "$c" | gzip -6 > "$OUT/Launchers/Audacity/system.tar.gz"
docker rm "$c" > /dev/null
cp "$MPC/launcher/"* "$OUT/Launchers/Audacity/"
cp "$MPC/README-MPC.md" "$OUT/Launchers/Audacity/README.txt"
chmod 755 "$OUT/Launchers/Audacity/run.sh"
ls -la "$OUT/Launchers/Audacity"
du -sh "$W/squashfs-root"
rm -rf "$W"
