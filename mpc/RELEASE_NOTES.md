Test version. Audacity 4.0.2 for ARM64, full screen on the MPC Live III.

Changes since v0.3 (v0.4 had these too, except switching between open menus with one tap)
- Menus and submenus open with one tap and stay open, also when switching from one menu to another. No more black edge around menus.
- File windows stay on the drive: "Computer" is gone, with a shortcut to the projects folder in its place.
- Tapping files and folders no longer opens the on-screen keyboard.
- External plugins removed: plugin manager, Nyquist plugin installer, plugin folders and FFmpeg library settings.
  Audacity's own effects are all still there. Preferences > Plugins is now Preferences > Effects.
- Cancelling the Open window no longer shows an error or leaves your project.
- Pinch zoom is faster.
- The logs include the sound device's inputs and levels (`sound.txt`), to look into quiet recordings.

Copy `Launchers/Audacity/` over the old one on the SD card (settings in `user/` are kept) and **save your MPC project
first**. Logs are on: `Launchers/Audacity/logs/`.

Unofficial; not made or supported by the Audacity team, Muse Group, inMusic or Akai.
