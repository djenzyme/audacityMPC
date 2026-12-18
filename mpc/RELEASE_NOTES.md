Test version. Audacity 4.0.2 for ARM64, full screen on the MPC Live III.

Changes since v0.5
- Mono recordings were 22 to 28 dB too quiet: all 26 channels of the MPC's sound device were averaged. Recording now
  uses only the two analogue inputs, at their real level.
- `INPUT_GAIN_DB` at the top of `run.sh` makes recordings louder still, for quiet sources.
- MPC buttons: PLAY plays and pauses (also pauses a recording), PLAY START plays from the beginning, STOP stops, REC starts
  and stops recording. Holding STOP for 1 second still quits (Audacity asks to save), 5 seconds longer forces it.

Copy `Launchers/Audacity/` over the old one on the SD card (settings in `user/` are kept) and **save your MPC project
first**. Logs are on: `Launchers/Audacity/logs/`.

Unofficial; not made or supported by the Audacity team, Muse Group, inMusic or Akai.
