# blue9-remaster

![blue9-remaster on Debian 13 with Xfce 4.20](docs/screenshot.png)

Shell script that gives an existing Debian or Ubuntu Xfce desktop the Mac OS 9
look of [Blue9](https://github.com/winblues/blue9). Blue9 is built on Fedora's
atomic edition and installed as a system image. blue9-remaster applies the
same themes, icons, fonts and panel layout to a system that is already
installed.

## Features

- Blue9 themes, icons, fonts, wallpapers, panel layout, login screen and boot
  splash
- Optional panel layout with a Mac OS 9 Control Strip and an Application
  Switcher
- Pixel icons for menus, toolbars, settings and the fcitx5 input method
  indicator (Mozc, Hangul)
- Event sounds and the Blue9 fastfetch logo
- Application Finder on a tap of the Super key
- Window tiling at the screen edges
- `update` from GitHub releases, `uninstall` in one command

## Requirements

- Xfce. Built for Debian 13 (trixie) with Xfce 4.20.
- `apt-get` (Debian, Ubuntu). The `dnf` path for Fedora is untested.
- `sudo`
- Internet access to the distribution's package repositories, `github.com`
  and `raw.githubusercontent.com`. The window manager theme is downloaded from
  `archive.xfce.org`, or from a copy of xfwm4-themes on GitHub when that
  server cannot be reached.

## Install

Download `blue9-remaster-<version>.tar.gz` from the Releases page.

    tar xzf blue9-remaster-1.0.1.tar.gz
    cd blue9-remaster-1.0.1
    sudo ./blue9-remaster.sh system

The system step asks two things, once each:

- Whether to add `splash` to the kernel command line. Plymouth shows the boot
  splash only with that argument, and a default Debian installation does not
  set it.
- Whether to install the programs that the Blue9 image ships: Audacious,
  Geany, Firefox and LibreOffice. Only the missing ones are installed.

`BLUE9_REMASTER_SPLASH` and `BLUE9_REMASTER_PROGRAMS`, set to `yes` or `no`,
answer in advance or change an answer later:

    sudo BLUE9_REMASTER_SPLASH=yes blue9-remaster system

Log out and log back in. Then run the user step as your own user, without
`sudo`, in a terminal inside the Xfce session:

    blue9-remaster user

Optional: load the panel layout with the Control Strip and the Application
Switcher, as in the screenshot.

    blue9-remaster strip

Log out and log back in again.

The system step installs the script as `blue9-remaster`, so the unpacked
folder can be deleted afterwards. The same commands work from a clone of this
repository.

## Commands

    blue9-remaster <command>

| Command | Run as | Description |
|---|---|---|
| `system` | root | Install the packages, themes, icons, fonts, panel layouts and boot splash. Install the script as `blue9-remaster`. |
| `user` | user, in the Xfce session | Apply the desktop settings, load the Blue9 panel layout and set the wallpapers. The current panel layout is saved as `~/xfce4-panel-backup-<time>.tar.bz2`. |
| `strip` | user, in the Xfce session | Load the panel layout with the Control Strip and the Application Switcher. The current panel layout is saved the same way. |
| `settings` | user, in the Xfce session | Apply the desktop settings again. The panel layout and the wallpapers are not changed. |
| `verify` | user, in the Xfce session | Print the installed version, the installed files, the resolved fonts and the current desktop settings. |
| `version` | any user | Print the script version, the installed version and the latest release. |
| `update` | user, in the Xfce session | Install the latest release. |
| `uninstall` | user | Reset the user's settings, then remove the installed files through `sudo`. |

To return from `strip` to the plain Blue9 layout:

    xfce4-panel-profiles load /usr/share/xfce4-panel-profiles/layouts/blue9-remaster.tar.bz2

The tab at the end of the Control Strip cycles three states: hidden behind
windows (default), collapsed, always visible. In the always visible state a
maximised window ends above the strip.

## Keys and windows

- Tap on the left Super key, or Alt+F2: Application Finder as a search box
- Window dragged to the left or right screen edge: half of the screen
- Window dragged to the top edge: maximised
- Window dragged to a corner: quarter of the screen

The system step installs `xcape` for the Super key. A shortcut bound to the
Super key alone in the Xfce keyboard settings conflicts with the Super+key
combinations, so `xcape` sends Alt+F2 on a tap of Super.

## Update

    blue9-remaster update

`update` downloads the latest release, compares its SHA-256 checksum with
`SHA256SUMS`, runs the system step of the new version through `sudo` and
applies the desktop settings again. The panel layout and the wallpapers are
kept. If the download or the checksum fails, nothing is changed. Log out and
log back in after an update.

## Uninstall

    blue9-remaster uninstall

1. Resets the desktop settings of the current user and loads the oldest
   `~/xfce4-panel-backup-<time>.tar.bz2`, the panel layout from before the
   first `user` step.
2. Removes the installed files through `sudo`, including the `blue9-remaster`
   command. The login screen, the boot splash, the kernel command line and
   an earlier fastfetch configuration are restored. Installed packages are
   kept.
3. Checks the system and reports anything that is left.

`sudo blue9-remaster uninstall` runs steps 2 and 3 only. On a machine with
several users, the other users run `blue9-remaster uninstall` first, because
the last run removes the command.

## Installed files

| Path | Content |
|---|---|
| `/usr/share/themes/Mac-OS-9` | GTK theme |
| `/usr/share/themes/Platinum/xfwm4` | Window manager theme |
| `/usr/share/icons/NineIcons` | Icon theme, with the additional icons from `resources/icons` |
| `/usr/share/backgrounds/Platinum9` | Wallpapers and the greeter background |
| `/usr/share/plymouth/themes/System8` | Boot splash |
| `/usr/share/fonts/blue9-remaster` | Charcoal, Monaco, CaskaydiaMono Nerd Font, Galmuri and PixelMplus fonts |
| `/etc/fonts/conf.d/70-blue9-remaster-cjk.conf` | fontconfig rule for Korean and Japanese text |
| `/etc/xdg/fastfetch/config.jsonc` | fastfetch configuration |
| `/usr/share/xfce4-panel-profiles/layouts/blue9-remaster.tar.bz2` | Blue9 panel layout |
| `/usr/share/xfce4-panel-profiles/layouts/blue9-remaster-strip.tar.bz2` | Panel layout with the Control Strip |
| `/usr/local/bin/blue9-remaster-strip-toggle` | Collapses and expands the Control Strip |
| `/usr/local/bin/blue9-remaster-menu-left` | Keeps the global menu at the left end of the panel |
| `/etc/xdg/autostart/blue9-remaster-menu-left.desktop` | Starts that helper with every Xfce session |
| `/usr/local/bin/blue9-remaster-desktop-menu` | Keeps the Desktop menu in the global menu after a click on the desktop |
| `/etc/xdg/autostart/blue9-remaster-desktop-menu.desktop` | Starts that helper with every Xfce session |
| `/etc/xdg/autostart/blue9-remaster-super-key.desktop` | Starts `xcape` for the Super key |
| `/etc/default/grub.d/blue9-remaster.cfg` | Adds `splash` to the kernel command line. Written only after confirmation. |
| `/usr/local/bin/blue9-remaster` | Link to the installed copy of the script |
| `/usr/share/blue9-remaster` | Installed copy of the script and resources, fastfetch logo, list of installed paths, version number, name of the earlier boot splash |

With LightDM installed, the system step also writes
`/etc/lightdm/lightdm-gtk-greeter.conf`. An existing greeter or fastfetch
configuration is kept next to the new file with the suffix
`.blue9-remaster-orig`.

The boot splash is set with `plymouth-set-default-theme` on Debian and Fedora
and with `update-alternatives` on Ubuntu.

## Credits

blue9-remaster reproduces [Blue9](https://github.com/winblues/blue9)
(Apache-2.0). Two files are derived from Blue9 at commit `32c23bb`:

- `blue9-remaster.sh`, from the Blue9 build scripts and configuration files
  listed in its header
- `resources/panel/config.txt`, which extends the Blue9 panel layout with the
  Control Strip and the Application Switcher

The system step downloads the works below from their own repositories. Their
files are not stored in this repository. The License column is what each
source states at the version the script pins.

| Work | Used for | Source | License |
|---|---|---|---|
| Blue9 | panel layout, fastfetch logo | [winblues/blue9](https://github.com/winblues/blue9) | Apache-2.0 |
| Platinum9.1 | NineIcons icon theme, Charcoal and Monaco fonts, wallpapers | [timnetworks/Platinum9](https://github.com/timnetworks/Platinum9), an expansion of [Platinum9](https://github.com/grassmunk/Platinum9) by grassmunk | not stated |
| System8 | boot splash | [vladkorotnev/System8](https://github.com/vladkorotnev/System8), taken from the Platinum9.1 archive | not stated |
| Mac OS 9 | GTK theme | [B00merang-Project/Mac-OS-9](https://github.com/B00merang-Project/Mac-OS-9) | GPL-3.0 |
| xfwm4-themes 4.10.0 | Platinum window theme | [Xfce](https://archive.xfce.org/src/art/xfwm4-themes/4.10/) | GPL-3.0 |
| CaskaydiaMono Nerd Font | terminal font | [ryanoasis/nerd-fonts](https://github.com/ryanoasis/nerd-fonts) | OFL-1.1 |
| Galmuri | Korean font | [quiple/galmuri](https://github.com/quiple/galmuri) | OFL-1.1 |
| PixelMplus | Japanese font | [itouhiro/PixelMplus](https://github.com/itouhiro/PixelMplus) | M+ FONT LICENSE |

Everything else was made for this project: all icons in `resources/icons`
(tray, menus, toolbars, settings, file types, session, input method), the
Control Strip and Application Switcher panels, the helper scripts in
`resources/bin` and `tools/make-release.sh`.
