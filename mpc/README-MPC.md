Audacity 4 for the MPC Live III (unofficial, test version)
==========================================================

This is the unmodified Audacity 4.0.2 release for ARM64 Linux, packed as a launcher for MPC 3.11 or
later. It is not made or supported by the Audacity team, Muse Group, inMusic or Akai.

INSTALL
1. Copy the folder Launchers/Audacity/ to the top of the MPC's SD card (exFAT). If there is already a
   Launchers folder, merge them.
2. On the MPC: Preferences > Enhancements > Enable Enhancements.
3. SAVE YOUR MPC PROJECT: the launcher stops the MPC software and restarts it when Audacity closes.
4. Mode menu > last page > Audacity. Unpacking to RAM takes a while before the picture appears.

FILES
Audacity reads and writes the drive it is installed on. Inside Audacity that drive is called /Drive,
and file dialogs start there. Projects go to Audacity4/Projects/ unless you choose another folder.
Settings and unsaved projects are in Launchers/Audacity/user/. Save projects before you quit.

QUIT
File > Quit. Or hold STOP for 1 second, or hold three fingers on the screen for 2 seconds: this closes
Audacity at once without asking to save. Keep holding 5 seconds longer to force it.

NOT DONE YET
Right click, on-screen keyboard, MPC buttons and pads, internet. A USB mouse and keyboard should work.

SETTINGS
At the top of run.sh: SCALE (size on screen), ROTATION, RENDERER, LOGS.
If something goes wrong, the folder Launchers/Audacity/logs/ shows what happened.

LICENCE AND SOURCE
Audacity: GPL version 3, https://github.com/audacity/audacity (tag Audacity-4.0.2); licence texts in
system.tar.gz under opt/audacity/licenses. Launcher and build: https://github.com/djenzyme/audacityMPC
(branch mpc, folder mpc). Ubuntu 24.04 parts: versions in opt/ubuntu-packages.txt, licences in
usr/share/doc, source at https://packages.ubuntu.com.
