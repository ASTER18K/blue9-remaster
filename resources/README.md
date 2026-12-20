# blue9-remaster resources

Status-context icons that the NineIcons theme does not ship.

NineIcons only contains actions, apps, categories, devices, menu, mimes and
places. Its `index.theme` declares `status`, `panel`, `notifications`, `stock`,
`emblems`, `animations`, `emotes` and `tools`, but none of those directories
exist in the theme. Every icon in the Xfce panel tray (volume, battery,
network, notifications) lives in the Status context, which is why they all fell
through to Adwaita.

These icons are drawn in the Mac OS 9 Platinum style: 1 px black outline,
Platinum grey shading, no antialiasing.

NineIcons also ships 115 dangling symlinks, most of them pointing into a size
directory the theme does not contain. `xfsm-logout`, `xfsm-reboot` and
`xfsm-shutdown` are among them, which is why the Xfce logout dialog showed
GTK's image-missing placeholder on three of its buttons. `blue9-remaster.sh`
installs real files for those names and repairs the rest, see "Dangling links"
below.

The panel/ directory adds a Mac OS 9 Control Strip, which blue9 does not have.
Mac OS 9 had no dock: it had the Control Strip pinned bottom left and the
Application Switcher as a tear-off palette. `blue9-remaster.sh strip` loads a
layout with both, kept separate from the plain blue9 layout so you can switch
back with `xfce4-panel-profiles load .../blue9-remaster.tar.bz2`.

## Layout

    icons/src/*.txt         16x16 ASCII dumps of the tray icon shapes
    icons/src/*-32.txt      32x32 ASCII dumps of the session icons
    icons/status/16,32,48/  tray icons: volume, battery, network, notification
    icons/ui/actions/       icons for menus, context menus and toolbars
    icons/ui/apps/          settings and program icons (org.xfce.* names),
                            input method icons of fcitx5
    icons/ui/categories/    menu categories
    icons/ui/devices/       printer, keyboard, mouse, display, disks
    icons/ui/status/        dialog icons: information, question, error
    icons/actions/32,64/    session icons: logout, reboot, shutdown, suspend,
                            hibernate, hybrid sleep, switch user, lock
    icons/apps/32,64/       same files, so the aliases NineIcons links to resolve
    icons/mimes/16,32/      file type icons: documents, binaries, scripts,
                            media, archives, applications
    icons/devices/16,32/    the computer icon
    icons/emblems/16/       symbolic link, read-only and unreadable badges
    icons/aliases.txt       extra names for icons in this set
    icons/app-aliases.txt   Xfce program names that use an icon NineIcons has
    icons/mkiconsui.py      regenerates everything under icons/ui
    icons/mkicons.py        regenerates the tray icons
    icons/mkicons32.py      regenerates the 32px session icons
    icons/mkiconsmime.py    regenerates mimes, devices and emblems
    panel/config.txt        panel layout with the Control Strip and the
                            Application Switcher
    panel/launcher-23/      Monitors module (xfce4-display-settings)
    panel/launcher-25/      the collapse tab
    bin/blue9-remaster-strip-toggle
                            collapses and expands the strip
    bin/blue9-remaster-menu-left
                            keeps the global menu at the left of the panel
    bin/blue9-remaster-desktop-menu
                            keeps the Desktop menu after a click on the desktop

## File manager icons

NineIcons does carry mime icons, but they come from a modern set: a
checkerboard page for application/octet-stream, an orange </> for text/html, a
page and pencil for executables. And it has no application-x-sharedlib at all,
so .so files fell through to Adwaita as a green diamond.

`icons/mimes/` replaces them with Platinum documents: black outline, white
page with a folded corner, and the hard drop shadow the theme's own pixel
icons (drive-harddisk, user-trash) have. Folder icons are left alone, NineIcons
already gets those right. Anything replaced is backed up next to it as
`<name>.png.orig`.

There are fourteen drawings: plain text, formatted document, spreadsheet,
presentation, raw data, script, HTML, image, audio, video, PDF, font, archive
and application. Every other name is mapped onto one of them in MIME_ALIASES
in mkiconsmime.py, including the office, e-book and source file artwork
NineIcons carries as separate modern pictures. After installation all 443
names in mimes/16 and all 443 in mimes/32 show one of the fourteen.

They come at 16 and 32 only, the two sizes NineIcons itself ships. GTK then
scales them to whatever the file manager asks for, exactly as it scales the
theme's folders, so files and folders stay equally sharp at every zoom level.
The 16 px versions are drawn by hand. Shrinking the 32 px drawings loses the
1 px outline.

Checked against every content type shared-mime-info registers (911 on the
test system), picking the icon name the way Thunar does: 879 end on a
NineIcons picture and none on Adwaita. The other 32 (inode/*, multipart/*,
x-content/*) have no themed icon in any theme. Before, 117 ended on Adwaita,
114 of those through the fallback name application-x-generic.

`icons/devices/` holds one icon, `computer`. NineIcons links that name to
video-display, a flat black LCD monitor, and that is what Thunar showed next
to "Computer" in the side pane. The replacement is a compact all-in-one in
Platinum greys. video-display itself is untouched and still used for display
settings.

`icons/emblems/` holds the three badges Thunar puts on files (symbolic link,
read-only, unreadable). NineIcons has no emblems, so those were Adwaita's.

## Thunar toolbar

Thunar 4.20 asks for symbolic icon names in its toolbar by default
(`misc-symbolic-icons-in-toolbar`, TRUE in thunar-preferences.c), for example
go-previous-symbolic. NineIcons has no symbolic icons, and GTK prefers a
symbolic icon from an inherited theme over a regular one from the selected
theme, so the toolbar showed Adwaita's thin line arrows. `blue9-remaster.sh user`
turns that preference off. Thunar then asks for go-previous, go-next, go-up
and go-home, which NineIcons has, and the toolbar matches the blue9
screenshot (taken on Xfce 4.18, where the preference does not exist).

To get the line icons back:

    xfconf-query -c thunar -p /misc-symbolic-icons-in-toolbar -s true

## Dangling links

Most of the 115 dangling links point at the right file name in the wrong
directory, for example apps/16/help-browser.png at
../../actions/16/help-contents.png while the picture sits in actions/24.
`repair_icon_symlinks` looks the picture up elsewhere in the theme, first
under the link's own name and then under the name it points at, and repeats
until nothing changes because links chain. Links in a 16 or 24 directory are
only pointed at pictures from a 16 or 24 directory and links in a 32 directory
at pictures from 32 up: GTK shows a fixed-size icon at its own pixel size
unless the application forces one, so a 32 px picture behind a 16 px name
would come out twice the size of its neighbours.

That rescues document-open, help-browser, preferences-system,
applications-system and user-bookmarks, among others. What is left has no
picture of a matching size in the theme and is removed, so GTK looks the name
up again instead of drawing the placeholder.

## CJK fonts and web pages

The pixel faces are for the Mac OS 9 interface only. If they are the only
ja/ko fonts installed, fontconfig will also hand them to web pages, which is
what turned Japanese Google results into pixel text.

`70-blue9-remaster-cjk.conf` has three parts.

**Part one** chains the pixel faces behind Charcoal, Monaco and CaskaydiaMono.
It matches three languages per interface face:

    ja   kana, and kanji when the session language is Japanese
    ko   hangul, and everything CJK when the session language is Korean
    xx   kanji in any other session

Pango tags a run with "xx" when its script has no language of its own, and
Han is such a script (compute_derived_language in pango/itemize.c). On an
English desktop a Japanese file name is therefore split into kana runs tagged
ja and kanji runs tagged xx. Without the xx rule the kana came out in
PixelMplus12 and the kanji in whatever fontconfig happened to rank next:
PixelMplus10 on a bare system, Noto Sans on one with more fonts.

Each chain is ONE `<edit>` with several `<string>` values. Separate `<edit>`
elements are each inserted directly behind the matched family, which reverses
their order. Written that way, Osaka ended up behind PixelMplus12 and a
user-supplied Osaka could never win.

**Part two** names Noto CJK in sans-serif, serif and monospace, so web content
gets a normal CJK face. `fonts-noto-cjk` is in the package list because this
part is a no-op without it. The bindings are weak on purpose: a named font
beats an unnamed one, which is enough, while a strong binding also put Noto in
front of the Latin default on a Japanese or Korean desktop. Three of the rules
have no language test. They are for pages in other languages that contain CJK
text.

**Part three** narrows the languages the pixel faces advertise to ja for
PixelMplus and ko for Galmuri. Both also contain Latin, so fontconfig listed
them for English, French, Russian and many more, and language support ranks
above a weak family name. On a bare system that put PixelMplus10 among the
first three fonts for `sans-serif:lang=en`, which is the list Firefox takes
for a generic family (FindGenericFamilies in gfxFcPlatformFontList.cpp), so
Japanese text on an English page was still drawn in pixels. This part is a
`target="scan"` rule and takes effect when the font cache is rebuilt.

Checked by reproducing that Firefox query for sans-serif, serif and monospace
in nine page languages on a font set cut down to DejaVu, Noto CJK and the
theme fonts: no pixel face in any of the 27 lists. Chrome 158 rendering a test
page on the same font set shows the same.

One case stays on Charcoal by design: a page that asks for `system-ui`.
Firefox resolves that to the desktop menu font (GetSystemUIFontFamilies in
gfx/thebes/gfxPlatformFontList.cpp), which is Charcoal here.

## Icon name aliases

Tray applications ask the icon theme for icons by name. nm-applet, for example,
asks for `nm-device-wired`, a name no theme here carries, so it fell through to
Adwaita and drew a coloured ethernet jack next to the Platinum ones.

`icons/aliases.txt` maps those names onto icons in this set. Everything listed
is copied into NineIcons under the alias name during `system`. The nm-applet
table came from running strings(1) on /usr/bin/nm-applet 1.36, so it covers all
of its states including the connecting animations.

Add a line and re-run `sudo ./blue9-remaster.sh system` to cover anything else:

    the-name-the-app-asks-for      an-icon-in-this-set

An alias only fills a gap. If NineIcons already has a working icon under the
name, the line is skipped, because the copy would be found first and hide the
theme's own picture.

The one thing this cannot fix is an application that sends raw pixel data over
D-Bus instead of an icon name. There is no name to intercept in that case.

## Menu, toolbar and settings icons

NineIcons has classic pixel icons for files, folders and many programs. Its
action icons are different: 108 of the 111 pictures in `actions/24` are smooth
modern artwork, and those are the icons of every menu and context menu. The
theme also has no `actions/16` directory, so GTK scaled the 24 pixel pictures
down for menus.

The Xfce programs ask for their own icons as `org.xfce.<program>`. NineIcons
has none of those names. Of the 52 icon names used by the menu entries on the
test system, 10 resolved inside NineIcons and 39 fell through to the modern
icons Xfce installs into hicolor.

`mkiconsui.py` draws replacements as 16x16 pixel grids in the Platinum manner:
black outline, flat fills, light from the top left, the lavender of the
theme's own arrows. The installer copies them into the theme:

- `actions/16`, plus the same drawing centred in a 24 pixel frame for
  `actions/24` and doubled for `actions/32`. The three arrows NineIcons
  already draws in pixel style at 24 pixels and its home folder are kept.
- `apps/16`, `apps/32` and `apps/48` for the settings dialogs and panel
  plugins.
- A few categories, devices and dialog icons that were smooth as well.

`app-aliases.txt` covers the programs for which NineIcons has a classic icon
under an older name, for example `org.xfce.terminal` and `utilities-terminal`.

The theme knows its action icons under several names through links in
`actions/24`. The installer repeats those links in `actions/16` and
`actions/32`, and adds a `-symbolic` name for every action icon. Programs and
GTK ask for names such as `edit-find-symbolic`. NineIcons has no symbolic
icons, so those requests went to the line drawings of Adwaita.

After installation 46 of the same 52 names resolve inside NineIcons. The rest
belong to programs that are not part of Xfce.

## Input method icons

fcitx5 shows the current input method in the tray and asks the icon theme for
the icon by name. Mozc and Hangul install their icons into hicolor: orange
squares for the Mozc modes and a three-coloured circle for Hangul.

`mkiconsui.py` draws a key cap for each of those names, with the character of
the mode on it:

    fcitx_mozc, fcitx_mozc_hiragana    あ
    fcitx_mozc_katakana_full           ア
    fcitx_mozc_katakana_half           ｱ
    fcitx_mozc_alpha_full              Ａ
    fcitx_mozc_alpha_half              A
    fcitx_mozc_direct                  A on a grey cap
    fcitx-hangul                       한

Mozc 2.29 (Debian 13) uses the names with underscores. Mozc 2.28
(Ubuntu 24.04) uses hyphens, for example `fcitx-mozc-hiragana`. Both sets are
installed. The characters are the bitmaps of PixelMplus10 and Galmuri9.

For a keyboard layout without an input method fcitx5 asks for
`input-keyboard-symbolic`. NineIcons has no icon under that name, so the tray
showed the line drawing of Adwaita. The keyboard in `icons/ui/devices` is now
installed under that name as well.

The icons inside the menu of the tray icon (Mozc tools, Hanja mode) are not
redrawn.

## Tray and Control Strip icons

The first version of these icons was black and white line art. Mac OS 9 drew
its small icons in colour, so `mkicons.py` now shades the inside of every
shape in Platinum grey and uses colour where it carries information: the
battery level is green, yellow at 20 percent and red at 10, warning and
notification icons are yellow, screens are lavender.

## Global menu position

On Debian 13 the global menu sat in the middle of the panel. Two things
combine there:

- xfce4-panel 4.20 packs every external plugin with "expand, do not fill"
  (`panel-plugin-external-wrapper-x11.c`), so a plugin that expands is centred
  in the space it receives. Version 4.18 embedded the plugin directly and it
  filled that space.
- The AppMenu plugin 25.04 turns its "expand" option on each time it starts
  (`this.set_expand(true)` in `xfce4-plugin-appmenu.vala`). Unchecking
  "Expand plugin on panel" in its properties moves the menu to the left, but
  only until the next login.

`blue9-remaster-menu-left` switches the option off through xfconf and then
waits for changes on the panel channel, so it corrects the plugin again after
a login, after `xfce4-panel -r` and after a panel layout is loaded. It is
started from `/etc/xdg/autostart/blue9-remaster-menu-left.desktop`.

## Desktop menu

With no window active the global menu shows the Desktop menu: Files,
Documents, Music, Pictures, Video. On Debian 13 a click on the wallpaper or on
a desktop icon replaced it with the bare name "Xfdesktop". Two things combine
there:

- The AppMenu plugin 25.04 checks the active window for the
  `_GTK_UNIQUE_BUS_NAME` property before it checks for the window type
  DESKTOP (`lookup_menu` in `lib/appmenu-wnck.vala`). A window with that
  property is handled as a GTK program, and only its name is shown when it
  exports no menu.
- xfdesktop 4.20 is a GtkApplication and adds its desktop window to it
  (`gtk_application_add_window` in `src/xfdesktop-application.c`), so the
  window has that property.

`blue9-remaster-desktop-menu` removes the property from the windows of
xfdesktop with `xprop`, which is why the system step installs `x11-utils`. It
then follows `_NET_CLIENT_LIST`, so a desktop window that is created later is
handled as well. It is started from
`/etc/xdg/autostart/blue9-remaster-desktop-menu.desktop`.

## Super key and window tiling

A tap on the left Super key opens the collapsed Application Finder: type a
few letters of a program name and press Enter. Xfce binds Alt+F2 to
`xfce4-appfinder --collapsed` already. A shortcut bound to the Super key
alone in the Xfce keyboard settings conflicts with the Super+key
combinations. `xcape` sends Alt+F2 when Super is pressed and released on its
own, and leaves Super+E and the other combinations alone. It is started from
`/etc/xdg/autostart/blue9-remaster-super-key.desktop`.

Dragging a window to the left or right screen edge makes it fill that half.
The top edge maximises it and a corner gives a quarter. xfwm4 has this built
in, but `clientMoveTile()` returns at once while `wrap_windows` is on, and
that is the default. The user step sets `wrap_windows` to false and
`tile_on_move` to true.

## Control Strip notes

xfce4-panel has no collapse-to-tab, so the tab cycles autohide-behavior:

    0  always visible, maximised windows stop above it
    1  hides while a window is under it, returns at the screen edge  (default)
    2  always collapsed to the corner

Both the Control Strip and the Application Switcher move together. The default
is 1, so the strip stays out of the way of maximised windows. In state 0 the
tab also switches on `enable-struts` for both panels, so they reserve their
height at the bottom edge and a maximised window ends above them. In states 1
and 2 it switches the option off again.

The strip layout keeps the notification bell in the menu bar, as the plain
blue9 layout does. The volume and power items of blue9's menu bar are in the
strip.

Panel positions use the SnapPosition enum from panel/panel-window.c:
8 is bottom left, 4 is bottom right, 6 is top left.

xfce4-panel-profiles silently discards any launcher whose Exec is not on PATH
(panelconfig.py check_exec). blue9-remaster.sh checks the Exec lines first and
warns rather than letting a module disappear without explanation.

## Editing

The grids are inside the generator scripts. Change one there, then
regenerate:

    python3 icons/mkicons.py icons/status/16 1   # tray icons, 16 px
    python3 icons/mkicons.py icons/status/32 2   # the same, doubled
    python3 icons/mkicons.py icons/status/48 3   # the same, tripled
    python3 icons/mkiconsui.py icons/ui          # menu, toolbar, settings icons
    python3 icons/mkicons32.py /tmp/out32        # 32px session icons
    python3 icons/mkiconsmime.py /tmp/outfm      # mimes, devices, emblems

Each script explains its characters at the top. In `mkiconsui.py` capitals
and digits are flat colours and lower case letters are materials that the
script shades.

## Installing

`blue9-remaster.sh system` picks this directory up automatically when it sits next
to the script. To do it by hand:

    sudo install -d /usr/share/icons/NineIcons/status/16
    sudo install -m 0644 icons/status/16/*.png /usr/share/icons/NineIcons/status/16/
    sudo gtk-update-icon-cache -f /usr/share/icons/NineIcons
