Audacity 4.0.2 for the Akai MPC Live III: full screen, with touch, an on-screen keyboard and the MPC's transport buttons.
Opens, records, saves and exports on the drive it is installed on.

**Install:** copy `Launchers/Audacity/` from the zip to the top of the MPC's SD card (over an older version: settings are
kept), switch on Enhancements, **save your MPC project**, and start Audacity from the Launchers page. Details in
`README.txt`.

v1.0.1: PLAY START always plays from the beginning, as on the MPC (in v1.0 it paused).

Changes since v0.6
- STOP pressed again when nothing is playing goes back to the beginning. PLAY plays and pauses, PLAY START always plays from
  the beginning. Hold STOP for 1 second to quit.
- No more black edges around pop-up panels.
- No log files by default, to spare the SD card (`LOGS=1` in `run.sh` turns them on).

Built from this repository without Audacity's online parts (cloud, updates, usage statistics) and external plugins.
Unofficial; not made or supported by the Audacity team, Muse Group, inMusic or Akai.
