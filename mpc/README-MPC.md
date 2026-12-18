Audacity 4 for the MPC Live III (unofficial)
============================================

Audacity 4.0.2 for ARM64 Linux without its online parts, packed as a launcher for MPC 3.11 or later.
It is not made or supported by the Audacity team, Muse Group, inMusic or Akai.

INSTALL
1. Copy the folder Launchers/Audacity/ to the top of the MPC's SD card (exFAT). If there is already a
   Launchers folder, merge them.
2. On the MPC: Preferences > Enhancements > Enable Enhancements.
3. SAVE YOUR MPC PROJECT: the launcher stops the MPC software and restarts it when Audacity closes.
4. Mode menu > last page > Audacity. Unpacking to RAM takes a while before the picture appears.

TOUCH
Tap                      click (tap twice quickly: double click)
Hold still               right click
Slide one finger         drag, select
Slide two fingers        scroll
Pinch                    zoom in and out
Tap with two fingers     on-screen keyboard on / off
The keyboard also opens by itself when you tap a text field or save. Shift, Ctrl and Alt last for one key.

MPC BUTTONS
PLAY         play, pause, continue (also while recording)
PLAY START   play from the beginning
STOP         stop playing or recording; again: back to the beginning; hold 1 second to quit
REC          start and stop recording

FILES
Audacity reads and writes the drive it is installed on. Inside Audacity that drive is called /Drive,
and file dialogs start there. Projects go to Audacity4/Projects/ unless you choose another folder.
Settings and unsaved projects are in Launchers/Audacity/user/.

QUIT
File > Exit. Or hold STOP for 1 second, or hold three fingers on the screen for 2 seconds: Audacity asks
to save if needed. Keep holding 5 seconds longer to force it (unsaved changes are lost).

SETTINGS
At the top of run.sh: SCALE (size on screen), ROTATION, RENDERER, LONG_PRESS_MS, INPUT_GAIN_DB
(louder recordings), LOGS.
If something goes wrong: set LOGS=1, try again, and look in Launchers/Audacity/logs/.

LICENCE AND SOURCE
Audacity: GPL version 3. Source of this version, launcher and build: https://github.com/djenzyme/audacityMPC
(branch mpc). Original: https://github.com/audacity/audacity (tag Audacity-4.0.2). Licence texts in
system.tar.gz under opt/audacity/licenses. Ubuntu 24.04 parts: versions in opt/ubuntu-packages.txt,
licences in usr/share/doc, source at https://packages.ubuntu.com.
