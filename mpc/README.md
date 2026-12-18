# How the MPC version works

Audacity (this repository at tag `Audacity-4.0.2`, plus the changes below) runs in a small Ubuntu 24.04 system that the
launcher unpacks to RAM and enters with `chroot`. That gives it the desktop libraries the MPC does not have.

| Layer | What it does |
| --- | --- |
| `launcher/run.sh` | Stops the MPC software, unpacks `system.tar.gz` to `/tmp/audacity-mpc`, mounts the drive it is on as `/Drive`, starts `session`, takes everything down again. It only deletes the RAM copy when `/proc/mounts` shows nothing mounted in it |
| `rootfs/session` | Inside: weston (DRM, rotation) > Xwayland (one full-screen X11 desktop) > openbox (`openbox.xml`) > Audacity |
| `mpc-touch.c` | Grabs the touch screen; gestures to mouse and keys (XTEST); on-screen keyboard; three-finger quit |
| `mpc-exit-button.c` | MPC buttons (ALSA sequencer): transport to `/tmp/mpc-cmd`, STOP held = quit |
| `mpc-inputs.c` | Finds the analogue inputs among the 26 recording channels; `session` writes `asound.conf` from it |
| `src/app/mpctextfocus.*` | In Audacity: tells the keyboard about text fields (`/tmp/mpc-text`), keeps file dialogs on the drive, fills in the save dialog, keeps its keys |
| `src/app/mpccontrols.*` | In Audacity: carries out the transport buttons |
| `patches/muse.patch` | Changes to the Muse framework submodule (menus, popups, file dialogs, log folder) |

Other changes in `src/` are marked with `MPC` comments. Switched off at build time (`ci/build-audacity.sh`): cloud, update
check, usage info, crash reports.

## Build and release

`.github/workflows/build-mpc.yml` on every push to `mpc`, on an ARM64 runner: builds Audacity (kept and reused while its
sources don't change), puts it over the official ARM64 release for the matching Qt and libraries, packs the system with
docker (`ci/build.sh`), and runs `ci/test.sh`: the launcher on an exFAT card as the MPC would, with a virtual 800x1280
screen and simulated finger taps (`ci/taps.txt`). Logs and screenshots go to the branch `ci-results`. A release is published
when the tests pass and `mpc/VERSION` holds a version that has no release yet.
