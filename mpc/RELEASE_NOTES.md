Test version. The unmodified Audacity 4.0.2 ARM64 release, full screen on the MPC Live III.

Changes since v0.1
- The picture no longer uses the display chip's own rotation, the likely cause of it flipping upside down and of touch
  seeming dead. To be confirmed on the MPC.
- Starts quicker: no waiting for an update check without internet.
- The log shows where fingers touch the screen.

Copy `Launchers/Audacity/` over the old one on the SD card (settings in `user/` are kept) and **save your MPC project
first**. Logs are on: `Launchers/Audacity/logs/`.

Unofficial; not made or supported by the Audacity team, Muse Group, inMusic or Akai.
