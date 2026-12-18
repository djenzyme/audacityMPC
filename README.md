# Audacity for the Akai MPC Live III

This fork (branch `mpc`) runs Audacity 4 full screen on the **Akai MPC Live III**, started from the MPC's Launchers menu
(MPC 3.11 or later, Enhancements on): open, record, edit, save and export on the SD card, with touch (tap, hold for right
click, two-finger scroll, pinch zoom), an on-screen keyboard and the MPC's PLAY, STOP and REC buttons.

- **Download:** [latest release](https://github.com/djenzyme/audacityMPC/releases/latest). Copy `Launchers/Audacity/` from the
  zip to the top of the MPC's SD card.
- **How to use it:** [mpc/README-MPC.md](mpc/README-MPC.md)
- **How the port works and how to build it:** [mpc/README.md](mpc/README.md)
- **Also for the MPC:** [Cardinal](https://github.com/djenzyme/CardinalMPC),
  [miRack](https://github.com/djenzyme/MiRackMPC), [MilkyTracker](https://github.com/djenzyme/MilkyTrackerMPC),
  [ScummVM](https://github.com/djenzyme/MPCScummVM).

This is an unofficial port, not made or supported by the Audacity team, Muse Group, inMusic or Akai. Cloud storage, update
checks, usage statistics and external plugins are left out. The original Audacity README follows.

---

# Audacity

[![Coverage](https://s3.us-east-1.amazonaws.com/extensions.musescore.org/test/code_coverage/au_coverage_badge.svg)](https://github.com/audacity/audacity/actions/workflows/au4_check_unit_tests.yml)

[**Audacity**](https://www.audacityteam.org) is an easy-to-use, multi-track audio editor and recorder for Windows, macOS, GNU/Linux and other operating systems. More info can be found on https://www.audacityteam.org

## This repository is currently undergoing major structural change.

We're currently working on Audacity 4, which means an entirely new UI and also refactorings aplenty. As such, the `master` branch is currently not particularly friendly to new contributors. It is still possible to submit patches to Audacity 3.x; make sure you branch off `audacity3` if you choose to do so. Build instructions for 3.x can be found [here](https://github.com/audacity/audacity/blob/release-3.7.0/BUILDING.md); build instructions for Audacity 4 can be found [here](https://github.com/audacity/audacity/blob/master/BUILDING.md).

You can stay updated with our efforts on [YouTube](https://youtube.com/@audacity), [Discord](https://discord.gg/audacity) and [our blog](https://audacityteam.org/blog).

## License

Audacity is open source software licensed GPLv3. Most code files are GPLv2-or-later, with the notable exceptions being `/au3/lib-src` (which contains third party libraries), as well as VST3-related code. Documentation is licensed CC-by 3.0 unless otherwise noted. Details can be found in the [license file](LICENSE.txt).
