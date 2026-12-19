#!/usr/bin/env bash
#
# blue9-remaster.sh
#
# Reproduce the Blue9 (github.com/winblues/blue9) Mac OS 9 desktop look on a
# plain Xfce system, without using the Blue9 atomic image.
#
# Derived from blue9 @ 32c23bb89d0b683d045bc642273bdd5d8d4a97c4 (2025-09-24):
#   recipes/recipe.yml
#   files/scripts/00-image-info.sh, 01-main.sh, 10-platinum9.sh,
#                 11-b00merang.sh, 22-fonts.sh, 90-finalize.sh
#   files/system/usr/share/xfconf-profile/default.json
#   files/system/usr/share/ublue-os/fastfetch.jsonc, blue9.ansi
#   files/system/etc/lightdm/lightdm-gtk-greeter.conf
#   files/system/usr/share/winblues/chezmoi/.chezmoiscripts/*
#
# First installation, from an unpacked release:
#   sudo ./blue9-remaster.sh system   # packages, themes, icons, fonts, splash
#   ./blue9-remaster.sh user          # settings, panel layout, wallpapers
#   ./blue9-remaster.sh strip         # optional: Control Strip panel layout
#   ./blue9-remaster.sh verify        # print what actually took effect
#
# Run "system", then log out and back in, then run "user".
#
# The system step also installs this script as "blue9-remaster". From then on:
#   blue9-remaster version          # this copy, what is installed, latest release
#   blue9-remaster update           # download the latest release and install it
#   blue9-remaster settings         # re-apply the desktop settings, nothing else
#   blue9-remaster uninstall        # your settings and panel, then all files
#   sudo blue9-remaster uninstall   # the installed files only
#
# Deviations from the blue9 build, and why:
#   - Platinum window theme comes from the upstream xfwm4-themes source on
#     Debian and Ubuntu. That package was removed from Debian and is not in
#     current Ubuntu releases. Fedora still ships it.
#   - Boot splash: plymouth-set-default-theme where it exists (Fedora and
#     Debian), update-alternatives where it does not (Ubuntu).
#   - Kernel argument "splash": blue9 is an image that boots with the splash
#     enabled. A Debian installation does not put "splash" on the kernel
#     command line, so the system step asks once whether to add it. See
#     plan_kernel_splash.
#   - Programs: blue9 is an image and comes with Audacious, Firefox, Geany,
#     LibreOffice and Emote. The system step asks once whether to install
#     the ones Debian packages. See plan_blue9_programs.
#   - Settings are applied by the "user" command. blue9 applies them at the
#     first login of every user through its winblues-chezmoi service.
#   - Wallpapers are written per monitor name taken from xrandr instead of
#     grepping properties that may not exist yet. See set_wallpapers.
#   - Korean and Japanese fallback fonts are added. blue9 does not ship any,
#     and Charcoal, Monaco and CaskaydiaMono contain no CJK glyphs at all.
#   - os-release is NOT rewritten. blue9 does that to brand itself; doing it
#     on an installed Debian or Ubuntu would break package tooling.

set -euo pipefail

# One number for the script and everything it installs. tools/make-release.sh
# reads it from this line, the system step writes it to VERSION_STAMP, and
# "update" compares that stamp with the latest release. Bump it for every
# release, however small.
VERSION="1.0.0"

# Where releases are published: "owner/name" of the GitHub repository. While
# this is empty, "version" reports only what is installed and "update" stops
# with a message. BLUE9_REMASTER_RELEASE_URL in the environment replaces the
# whole base URL, for a mirror or a test server.
RELEASE_REPO="ASTER18K/blue9-remaster"

# Resolved before anything changes directory. readlink -f follows a symlink
# first, so calling the script through a link in PATH still finds resources/
# next to the real file rather than next to the link.
SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"
RESOURCE_DIR="${SCRIPT_DIR}/resources"

# Upstream sources are pinned to exact commits and tags, never to a branch,
# so that one release of this script installs the same files today and in a
# year. To pick up an upstream change, put the new commit here, test, and
# cut a release.
PLATINUM9_COMMIT="f0b7214e00a72ca8c0b71a949f1268db90dc216a"
PLATINUM9_URL="https://github.com/timnetworks/Platinum9/archive/${PLATINUM9_COMMIT}.zip"
MACOS9_COMMIT="ca8a5d2a3fb1976cf904133574a3d0022ac2cf71"
MACOS9_URL="https://github.com/B00merang-Project/Mac-OS-9/archive/${MACOS9_COMMIT}.zip"
NERDFONT_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/v3.3.0/CascadiaMono.zip"
NERDFONT_FILE="CaskaydiaMonoNerdFont-Regular.ttf"
BLUE9_COMMIT="32c23bb89d0b683d045bc642273bdd5d8d4a97c4"
PANEL_CONFIG_URL="https://raw.githubusercontent.com/winblues/blue9/${BLUE9_COMMIT}/files/system/usr/share/winblues/chezmoi/dot_local/share/xfce-panel-profile/config.txt"
ANSI_LOGO_URL="https://raw.githubusercontent.com/winblues/blue9/${BLUE9_COMMIT}/files/system/usr/share/ublue-os/blue9.ansi"
XFWM4_THEMES_TARBALL="https://archive.xfce.org/src/art/xfwm4-themes/4.10/xfwm4-themes-4.10.0.tar.bz2"
XFWM4_THEMES_SHA256="3214d5f00e9703b5e8c9e7c3287d606dedec7285ceb4d5db332e93ada66fd575"
XFWM4_THEMES_MIRROR_COMMIT="7f2ed4fb98e5d09d612dc2c7b446afb11be0b17c"
XFWM4_THEMES_MIRROR="https://github.com/Distrotech/xfwm4-themes/archive/${XFWM4_THEMES_MIRROR_COMMIT}.zip"
# Korean and Japanese pixel fonts. Galmuri is SIL OFL 1.1 and covers ko, ja
# and Latin. PixelMplus is under the M+ FONT LICENSE and is the closer match
# for the Osaka era Japanese bitmap look.
GALMURI_URL="https://github.com/quiple/galmuri/archive/refs/tags/v2.40.4.zip"
PIXELMPLUS_URL="https://github.com/itouhiro/PixelMplus/archive/refs/tags/v1.0.0.zip"

FONT_DIR="/usr/share/fonts/blue9-remaster"
ASSET_DIR="/usr/share/blue9-remaster"
# The system step keeps a copy of this script and resources/ here and links
# it into PATH, so "update" and "uninstall" work without the download folder.
TOOLKIT_DIR="${ASSET_DIR}/toolkit"
LAUNCHER="/usr/local/bin/blue9-remaster"
# Version of what is installed, and the list of paths the system step put on
# this machine. "uninstall" removes exactly that list, and a later version
# uses it to clear away what it no longer installs.
VERSION_STAMP="${ASSET_DIR}/VERSION"
MANIFEST="${ASSET_DIR}/manifest"
MANIFEST_NEW=""
PLATINUM_WM_DIR="/usr/share/themes/Platinum/xfwm4"
GREETER_CONF="/etc/lightdm/lightdm-gtk-greeter.conf"
ICON_THEME_DIR="/usr/share/icons/NineIcons"
FONTCONF="/etc/fonts/conf.d/70-blue9-remaster-cjk.conf"
FASTFETCH_CONF="/etc/xdg/fastfetch/config.jsonc"
PANEL_LAYOUT="/usr/share/xfce4-panel-profiles/layouts/blue9-remaster.tar.bz2"
STRIP_LAYOUT="/usr/share/xfce4-panel-profiles/layouts/blue9-remaster-strip.tar.bz2"
STRIP_TOGGLE="/usr/local/bin/blue9-remaster-strip-toggle"
PLYMOUTH_THEME="System8"
# The boot splash that was selected before the system step changed it. Only
# written where plymouth-set-default-theme exists (Debian, Fedora).
PLYMOUTH_PREVIOUS="${ASSET_DIR}/plymouth-previous"
# Kernel argument for the boot splash, see plan_kernel_splash. grub-mkconfig
# on Debian and Ubuntu reads the drop-in directory after /etc/default/grub.
GRUB_DEFAULTS="/etc/default/grub"
GRUB_DROPIN_DIR="/etc/default/grub.d"
SPLASH_DROPIN="${GRUB_DROPIN_DIR}/blue9-remaster.cfg"
SPLASH_MARK="# Written by blue9-remaster"
# "yes" or "no": the answer to the question the system step asks once.
SPLASH_ANSWER="${ASSET_DIR}/kernel-splash"
SPLASH_PLAN="none"
# Programs that the blue9 image ships, as "Debian package:command to look
# for". Emote, its emoji picker, has no Debian package. See
# plan_blue9_programs.
BLUE9_PROGRAMS="audacious:audacious geany:geany firefox-esr:firefox-esr,firefox libreoffice:libreoffice,soffice"
PROGRAMS_ANSWER="${ASSET_DIR}/blue9-programs"
PROGRAMS_PLAN="none"
PROGRAMS_MISSING=""
# Session helpers, see install_session_helpers.
MENU_LEFT="/usr/local/bin/blue9-remaster-menu-left"
AUTOSTART_DIR="/etc/xdg/autostart"
MENU_LEFT_AUTOSTART="${AUTOSTART_DIR}/blue9-remaster-menu-left.desktop"
DESKTOP_MENU="/usr/local/bin/blue9-remaster-desktop-menu"
DESKTOP_MENU_AUTOSTART="${AUTOSTART_DIR}/blue9-remaster-desktop-menu.desktop"
SUPER_KEY_AUTOSTART="${AUTOSTART_DIR}/blue9-remaster-super-key.desktop"
# xcape passes a tap on the left Super key on as this key combination, which
# a stock Xfce binds to FINDER_COMMAND. The names are X keysym names: xcape
# rejects "Alt" and wants "Alt_L".
SUPER_KEY_MAP="Super_L=Alt_L|F2"
FINDER_SHORTCUT="/commands/custom/<Alt>F2"
FINDER_COMMAND="xfce4-appfinder --collapsed"
UI_FONT="Charcoal"
MONO_FONT="CaskaydiaMono Nerd Font"
KO_FONT="Galmuri11"
KO_MONO_FONT="GalmuriMono11"
CJK_SANS="Noto Sans CJK"
JA_FONT="PixelMplus12"
WORKDIR=""

log()  { printf '[INFO] %s\n' "$*"; }
show() { printf '  %-34s %s\n' "$1" "$2"; }
warn() { printf '[WARN] %s\n' "$*" >&2; }
die()  { printf '[NG] %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------- helpers ---

download() {
    local url="$1" dest="$2"
    if ! wget -q -O "$dest" "$url"; then
        rm -f "$dest"
        return 1
    fi
    if [ ! -s "$dest" ]; then
        rm -f "$dest"
        return 1
    fi
    return 0
}

unpack_zip() {
    # Unpack $1 into a fresh directory $2 and print the single top-level
    # directory it contains. GitHub names that directory after the ref the
    # archive was made from (repo-master, repo-<commit>), so nothing in this
    # script may depend on the name.
    local zip="$1" dest="$2" top

    rm -rf "$dest"
    mkdir -p "$dest"
    unzip -oq "$zip" -d "$dest" || return 1
    top=$(find "$dest" -mindepth 1 -maxdepth 1 -type d -print -quit)
    [ -n "$top" ] || return 1
    printf '%s\n' "$top"
}

self_name() {
    # What to call this script in the hints it prints: the installed command
    # once the launcher exists, the path it was started with before that.
    if [ -x "$LAUNCHER" ]; then
        basename "$LAUNCHER"
    else
        printf '%s\n' "$0"
    fi
}

# ---------------------------------------------------------------- manifest --

record_path() {
    # Note that the system step now owns $1. Only whole paths that this script
    # creates and may later delete again belong here.
    [ -n "$MANIFEST_NEW" ] || return 0
    printf '%s\n' "$1" >>"$MANIFEST_NEW"
}

was_recorded() {
    # True if an earlier system step recorded $1.
    [ -f "$MANIFEST" ] && grep -qxF "$1" "$MANIFEST"
}

keep_record() {
    # For a step that had to be skipped this time (a download failed, a
    # resource is missing): if an earlier run installed $1, keep owning it.
    # Without this the cleanup at the end would treat it as dropped by this
    # version and delete a file that was working.
    if was_recorded "$1" && [ -e "$1" ]; then
        record_path "$1"
    fi
}

path_is_removable() {
    # Guard for everything that is deleted because a manifest says so. The
    # manifest is a plain file, and a damaged line or an empty variable in a
    # future version must not turn into "rm -rf /usr/share/icons". Accept
    # only an absolute path without "..", inside one of the places this
    # script installs to, and at least four components deep, for example
    # /usr/share/icons/NineIcons but not /usr/share/icons.
    local path="${1%/}" depth=0 part
    local -a parts=()

    case "$path" in
        /usr/share/*|/usr/local/bin/*|/etc/fonts/conf.d/*|/etc/xdg/*) ;;
        *) return 1 ;;
    esac
    case "$path" in
        *"/../"*|*"/.."|*"/./"*|*"//"*) return 1 ;;
    esac

    IFS='/' read -r -a parts <<<"$path"
    for part in "${parts[@]}"; do
        [ -z "$part" ] || depth=$((depth + 1))
    done
    [ "$depth" -ge 4 ]
}

remove_recorded_path() {
    # Delete one manifest entry. Returns 1 if the guard refused it.
    local path="${1%/}"

    if ! path_is_removable "$path"; then
        warn "Refusing to remove '$1': not a path this script installs"
        return 1
    fi
    if [ -e "$path" ] || [ -L "$path" ]; then
        rm -rf "$path"
    fi
    return 0
}

sbin_tool() {
    # Print the path of an administration tool, or nothing. Root reached
    # through a plain "su" on Debian keeps the PATH of the user, which has no
    # sbin directory, and neither has the user who runs "verify".
    local name="$1" dir
    if command -v "$name" >/dev/null 2>&1; then
        command -v "$name"
        return 0
    fi
    for dir in /usr/sbin /sbin; do
        if [ -x "${dir}/${name}" ]; then
            printf '%s\n' "${dir}/${name}"
            return 0
        fi
    done
    return 0
}

rebuild_initramfs() {
    local tool
    tool=$(sbin_tool update-initramfs)
    if [ -n "$tool" ]; then
        "$tool" -u || warn "update-initramfs failed, run it yourself before rebooting"
    else
        warn "update-initramfs not found, regenerate the initramfs yourself"
    fi
}

owned_by_package() {
    # True if the distribution's package manager installed $1.
    if command -v dpkg-query >/dev/null 2>&1 && dpkg-query -S "$1" >/dev/null 2>&1; then
        return 0
    fi
    if command -v rpm >/dev/null 2>&1 && rpm -qf "$1" >/dev/null 2>&1; then
        return 0
    fi
    return 1
}

# ---------------------------------------------------------------- versions --

installed_version() {
    # Print the version the last system step recorded, or nothing.
    local v=""

    if [ -f "$VERSION_STAMP" ]; then
        IFS= read -r v <"$VERSION_STAMP" || true
    fi
    printf '%s\n' "$v"
}

valid_version() {
    [[ "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
}

version_gt() {
    # True if version $1 is newer than version $2.
    local newest

    [ "$1" != "$2" ] || return 1
    newest=$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -n 1)
    [ "$newest" = "$1" ]
}

release_base_url() {
    # Print the URL that release downloads hang off, or fail if no place to
    # fetch releases from is configured.
    if [ -n "${BLUE9_REMASTER_RELEASE_URL:-}" ]; then
        printf '%s\n' "${BLUE9_REMASTER_RELEASE_URL%/}"
        return 0
    fi
    [ -n "$RELEASE_REPO" ] || return 1
    printf 'https://github.com/%s/releases\n' "$RELEASE_REPO"
}

latest_version() {
    # Print the version of the newest release under base URL $1. Every
    # release carries a small asset called VERSION for this, and GitHub
    # serves the newest release's assets under releases/latest/download/, so
    # no API call and no JSON parsing is needed.
    local base="$1" tmp v=""

    tmp=$(mktemp /tmp/blue9-remaster-version.XXXXXX)
    if ! download "${base}/latest/download/VERSION" "$tmp"; then
        rm -f "$tmp"
        return 1
    fi
    IFS= read -r v <"$tmp" || true
    rm -f "$tmp"
    v=${v%$'\r'}
    valid_version "$v" || return 1
    printf '%s\n' "$v"
}

detect_distro() {
    if command -v dnf >/dev/null 2>&1 || command -v dnf5 >/dev/null 2>&1; then
        echo "fedora"
    elif command -v apt-get >/dev/null 2>&1; then
        echo "debian"
    else
        die "Unsupported package manager. Only dnf and apt-get are handled."
    fi
}

# ---------------------------------------------------------------- packages --

install_packages_fedora() {
    log "Installing base packages (Fedora)"
    dnf -y install \
        ImageMagick \
        bzip2 \
        fastfetch \
        fontconfig \
        google-noto-sans-cjk-fonts \
        gtk-update-icon-cache \
        libnotify \
        plymouth-plugin-script \
        plymouth-scripts \
        tar \
        unzip \
        wget \
        xfce4-panel-profiles \
        xfwm4-themes \
        xrandr

    log "Enabling the Terra repository for the Xfce appmenu plugin"
    dnf -y install --nogpgcheck \
        --repofrompath "terra,https://repos.fyralabs.com/terra\$releasever" \
        terra-release terra-release-extras

    log "Installing the global menu (appmenu) packages"
    dnf -y install \
        xfce4-vala-panel-appmenu-plugin \
        vala-panel-appmenu-gtk-module

    log "Disabling the Terra repository again"
    dnf -y config-manager setopt "terra*".enabled=false || \
        warn "Could not disable the Terra repository, do it by hand if you care"
}

apt_install_if_available() {
    local wanted=("$@")
    local available=() missing=() pkg policy

    for pkg in "${wanted[@]}"; do
        # Deliberately no pipe here. Under "set -o pipefail" a construct like
        # "apt-cache show pkg | grep -q ..." reports failure for every package,
        # because grep exits at the first match and apt-cache then dies on
        # SIGPIPE. That silently marks everything as unavailable.
        policy=$(apt-cache policy "$pkg" 2>/dev/null || true)
        if [ -n "$policy" ] && [[ "$policy" == *"Candidate:"* ]] \
           && [[ "$policy" != *"Candidate: (none)"* ]]; then
            available+=("$pkg")
        else
            missing+=("$pkg")
        fi
    done

    if [ "${#available[@]}" -gt 0 ]; then
        DEBIAN_FRONTEND=noninteractive apt-get -y install "${available[@]}"
    fi
    if [ "${#missing[@]}" -gt 0 ]; then
        warn "Not available in this release, skipped: ${missing[*]}"
    fi
}

install_packages_debian() {
    log "Installing base packages (Debian/Ubuntu)"
    # A single unreachable third-party repository makes apt-get update exit
    # non-zero. That must not kill the run.
    apt-get update || warn "apt-get update reported errors, continuing with the lists that were refreshed"
    # xfwm4-themes is deliberately absent here, see install_platinum_wm_theme.
    # python3-psutil is imported by xfce4-panel-profiles (panelconfig.py), but
    # the 1.0.14-1 package in Ubuntu 24.04 does not depend on it and the tool
    # dies with ModuleNotFoundError. Debian fixed that in 1.0.14-2 (bug
    # #1056704), so on Debian 13 this line changes nothing.
    # xcape turns a tap on the Super key into Alt+F2, which opens the
    # Application Finder. A shortcut bound to the Super key alone in the Xfce
    # keyboard settings conflicts with the Super+key combinations.
    # xfce4-pulseaudio-plugin, xfce4-power-manager-plugins and xfce4-notifyd
    # provide the pulseaudio, power-manager-plugin and notification-plugin
    # items of the blue9 panel layout. xfce4-panel leaves out an item whose
    # plugin is not installed and says nothing.
    # x11-utils has xprop, which blue9-remaster-desktop-menu uses to keep
    # the Desktop menu in the global menu on Xfce 4.20.
    # libcanberra-gtk3-module and sound-theme-freedesktop play the event
    # sounds that the blue9 settings switch on (Net/EnableEventSounds). The
    # base image of blue9 installs libcanberra-gtk3 for that.
    apt_install_if_available \
        appmenu-gtk2-module \
        appmenu-gtk3-module \
        appmenu-registrar \
        bzip2 \
        fastfetch \
        fontconfig \
        fonts-noto-cjk \
        imagemagick \
        libcanberra-gtk3-module \
        libnotify-bin \
        plymouth-themes \
        python3-psutil \
        sound-theme-freedesktop \
        tar \
        unzip \
        gtk-update-icon-cache \
        wget \
        x11-utils \
        x11-xserver-utils \
        xcape \
        xfce4-appmenu-plugin \
        xfce4-notifyd \
        xfce4-panel-profiles \
        xfce4-power-manager-plugins \
        xfce4-pulseaudio-plugin
}

plan_blue9_programs() {
    # blue9 is an image and comes with programs: Audacious from its package
    # list, and Firefox, Geany, LibreOffice and Emote as Flatpaks. On a
    # system that is already installed that is the user's decision, so the
    # system step asks once, at its start, and remembers the answer.
    # BLUE9_REMASTER_PROGRAMS=yes or =no answers in advance.
    local answer="" reply="" entry pkg commands cmd found

    PROGRAMS_PLAN="none"
    PROGRAMS_MISSING=""
    case "${BLUE9_REMASTER_PROGRAMS:-}" in
        yes|no) answer="$BLUE9_REMASTER_PROGRAMS" ;;
        "") ;;
        *) die "BLUE9_REMASTER_PROGRAMS must be yes or no" ;;
    esac
    [ "$(detect_distro)" = "debian" ] || return 0

    for entry in $BLUE9_PROGRAMS; do
        pkg=${entry%%:*}
        commands=${entry#*:}
        found=0
        for cmd in ${commands//,/ }; do
            if command -v "$cmd" >/dev/null 2>&1; then
                found=1
            fi
        done
        [ "$found" -eq 1 ] || PROGRAMS_MISSING="${PROGRAMS_MISSING} ${pkg}"
    done
    PROGRAMS_MISSING="${PROGRAMS_MISSING# }"
    if [ -z "$PROGRAMS_MISSING" ]; then
        log "The programs that blue9 ships are installed already"
        return 0
    fi

    if [ -z "$answer" ] && [ -f "$PROGRAMS_ANSWER" ]; then
        log "Programs of blue9: answered '$(head -n 1 "$PROGRAMS_ANSWER")' in an earlier run, not asked again."
        log "To change it: sudo BLUE9_REMASTER_PROGRAMS=yes $(self_name) system"
        return 0
    fi
    if [ -z "$answer" ]; then
        if [ ! -t 0 ]; then
            log "Programs of blue9: not asked, there is no terminal."
            log "To install them: sudo BLUE9_REMASTER_PROGRAMS=yes $(self_name) system"
            return 0
        fi
        echo
        echo "The blue9 image comes with Audacious, Geany, Firefox and LibreOffice."
        echo "Not installed here: ${PROGRAMS_MISSING}"
        read -r -p "Install them with apt? [y/N] " reply || reply=""
        case "$reply" in
            y|Y|yes|Yes|YES) answer="yes" ;;
            *) answer="no" ;;
        esac
    fi

    if [ "$answer" = "yes" ]; then
        PROGRAMS_PLAN="install"
    else
        PROGRAMS_PLAN="decline"
    fi
}

install_blue9_programs() {
    [ "$PROGRAMS_PLAN" = "install" ] || return 0
    log "Installing the programs that blue9 ships: ${PROGRAMS_MISSING}"
    # shellcheck disable=SC2086
    apt_install_if_available $PROGRAMS_MISSING
}

save_programs_answer() {
    case "$PROGRAMS_PLAN" in
        install)
            install -d "$ASSET_DIR"
            printf 'yes\n' >"$PROGRAMS_ANSWER"
            ;;
        decline)
            install -d "$ASSET_DIR"
            printf 'no\n' >"$PROGRAMS_ANSWER"
            log "The programs of blue9 are not installed."
            log "To install them later: sudo BLUE9_REMASTER_PROGRAMS=yes $(self_name) system"
            ;;
    esac
}

# ------------------------------------------------------------------ assets --

install_platinum_wm_theme() {
    # Leave a Platinum theme that a package provides alone (xfwm4-themes on
    # Fedora) and do not record it, so uninstall will not remove it either.
    # Anything else at that path is this script's own copy, from this version
    # or from one that predates the manifest, and is replaced so that it
    # follows the pinned source.
    if [ -d "$PLATINUM_WM_DIR" ] && ! was_recorded "$PLATINUM_WM_DIR" \
       && owned_by_package "${PLATINUM_WM_DIR}/themerc"; then
        log "Platinum xfwm4 theme is provided by a package, leaving it alone"
        return 0
    fi

    log "Installing the Platinum xfwm4 theme from upstream sources"
    cd "$WORKDIR"

    local ok=0 got
    if download "$XFWM4_THEMES_TARBALL" xfwm4-themes.tar.bz2; then
        got=$(sha256sum xfwm4-themes.tar.bz2 | awk '{print $1}')
        if [ "$got" = "$XFWM4_THEMES_SHA256" ]; then
            tar xf xfwm4-themes.tar.bz2 && ok=1
        else
            warn "Checksum mismatch on the upstream tarball (got $got)"
        fi
    else
        warn "Upstream tarball not reachable"
    fi

    if [ "$ok" -eq 0 ]; then
        log "Falling back to the git mirror of xfwm4-themes"
        download "$XFWM4_THEMES_MIRROR" xfwm4-themes.zip || \
            die "Could not obtain the xfwm4-themes source from either location"
        unzip -oq xfwm4-themes.zip
    fi

    local src
    src=$(find . -type d -path "*/themes/platinum" -print -quit)
    [ -n "$src" ] || die "platinum theme directory not found in the extracted source"

    rm -rf "$PLATINUM_WM_DIR"
    install -d "$PLATINUM_WM_DIR"
    install -m 0644 "$src"/*.xpm "$src"/themerc "$PLATINUM_WM_DIR/"
    record_path "$PLATINUM_WM_DIR"
    log "Installed $PLATINUM_WM_DIR from $src"
}

install_platinum9() {
    log "Installing Platinum9 icons, fonts, wallpapers and boot splash"
    cd "$WORKDIR"
    download "$PLATINUM9_URL" platinum9.zip || die "Could not download Platinum9"
    local src
    src=$(unpack_zip platinum9.zip "${WORKDIR}/platinum9") || \
        die "The Platinum9 archive did not unpack into a single directory"
    cd "$src"

    rm -rf "$ICON_THEME_DIR"
    cp -a NineIcons "$ICON_THEME_DIR"
    record_path "$ICON_THEME_DIR"

    install -d "$FONT_DIR"
    install -m 0644 Charcoal.ttf MONACO.TTF "$FONT_DIR/"
    record_path "$FONT_DIR"

    rm -rf /usr/share/backgrounds/Platinum9
    install -d /usr/share/backgrounds
    cp -a OS9-wallpaper /usr/share/backgrounds/Platinum9
    record_path /usr/share/backgrounds/Platinum9

    ( cd boot && unzip -oq System8-master.zip )
    rm -rf "/usr/share/plymouth/themes/${PLYMOUTH_THEME}"
    install -d /usr/share/plymouth/themes
    cp -a "boot/System8-master/${PLYMOUTH_THEME}" \
        "/usr/share/plymouth/themes/${PLYMOUTH_THEME}"
    record_path "/usr/share/plymouth/themes/${PLYMOUTH_THEME}"

    # blue9's 10-platinum9.sh refreshes the MIME database and the gdk-pixbuf
    # loader cache at this point. The loader tool is in PATH on Fedora and in
    # the library directory on Debian and Ubuntu.
    local loaders
    if command -v update-mime-database >/dev/null 2>&1; then
        update-mime-database /usr/share/mime >/dev/null 2>&1 || warn "update-mime-database failed"
    fi
    for loaders in /usr/bin/gdk-pixbuf-query-loaders-64 /usr/bin/gdk-pixbuf-query-loaders \
                   /usr/lib/*/gdk-pixbuf-2.0/gdk-pixbuf-query-loaders; do
        if [ -x "$loaders" ]; then
            "$loaders" --update-cache || warn "gdk-pixbuf-query-loaders --update-cache failed"
            break
        fi
    done
}

make_greeter_background() {
    # blue9 builds this with ImageMagick montage. With a single input file
    # montage emits one tile rather than a 10x10 grid, so pass the file 100
    # times to get the tiled result the layout actually implies.
    local src="/usr/share/backgrounds/Platinum9/Finder/OS9_Default.png"
    local dst="/usr/share/backgrounds/Platinum9/greeter.png"
    local -a tiles=()

    [ -f "$src" ] || { warn "Wallpaper $src missing, skipping greeter background"; return 0; }

    mapfile -t tiles < <(yes "$src" | head -n 100)

    if command -v magick >/dev/null 2>&1; then
        magick montage "${tiles[@]}" -tile 10x10 -geometry +0+0 "$dst" || \
            warn "montage failed, greeter will fall back to its default background"
    elif command -v montage >/dev/null 2>&1; then
        montage "${tiles[@]}" -tile 10x10 -geometry +0+0 "$dst" || \
            warn "montage failed, greeter will fall back to its default background"
    else
        warn "ImageMagick not found, skipping greeter background"
    fi
}

install_gtk_theme() {
    log "Installing the B00merang Mac-OS-9 GTK theme"
    cd "$WORKDIR"
    download "$MACOS9_URL" macos9.zip || die "Could not download the Mac-OS-9 theme"
    local src
    src=$(unpack_zip macos9.zip "${WORKDIR}/macos9") || \
        die "The Mac-OS-9 archive did not unpack into a single directory"
    rm -rf /usr/share/themes/Mac-OS-9
    cp -a "$src" /usr/share/themes/Mac-OS-9
    record_path /usr/share/themes/Mac-OS-9
}

install_nerd_font() {
    log "Installing ${NERDFONT_FILE} for the terminal"
    cd "$WORKDIR"
    download "$NERDFONT_URL" CascadiaMono.zip || die "Could not download CascadiaMono.zip"
    # Extract only the one face that is actually used, the archive holds 38.
    unzip -oj CascadiaMono.zip "$NERDFONT_FILE" -d "$FONT_DIR" >/dev/null
    chmod 0644 "${FONT_DIR}/${NERDFONT_FILE}"
}

install_cjk_fonts() {
    log "Installing Korean and Japanese pixel fonts"
    cd "$WORKDIR"
    install -d "$FONT_DIR"

    if download "$GALMURI_URL" galmuri.zip; then
        unzip -oq galmuri.zip
        local g
        g=$(find . -type d -name dist -path "*galmuri*" -print -quit)
        if [ -n "$g" ]; then
            install -m 0644 "$g"/Galmuri9.ttf "$g"/Galmuri11.ttf "$g"/Galmuri11-Bold.ttf \
                "$g"/Galmuri14.ttf "$g"/GalmuriMono11.ttf "$FONT_DIR/" 2>/dev/null || \
                warn "Some Galmuri faces were missing from the archive"
        else
            warn "Galmuri dist directory not found in the archive"
        fi
    else
        warn "Could not download Galmuri, Korean text will fall back to the system font"
    fi

    if download "$PIXELMPLUS_URL" pixelmplus.zip; then
        unzip -oq pixelmplus.zip
        local p
        p=$(find . -type f -name "PixelMplus12-Regular.ttf" -print -quit)
        if [ -n "$p" ]; then
            install -m 0644 "$(dirname "$p")"/PixelMplus1*.ttf "$FONT_DIR/"
        else
            warn "PixelMplus faces not found in the archive"
        fi
    else
        warn "Could not download PixelMplus, Japanese text will fall back to Galmuri"
    fi
}

install_status_icons() {
    # NineIcons ships no Status context at all, so every tray icon (volume,
    # battery, network, notifications) falls through to Adwaita. These are
    # hand-drawn 16x16 replacements in the Platinum style.
    local src="${RESOURCE_DIR}/icons/status"
    local size count=0

    if [ ! -d "$src" ]; then
        warn "resources/icons/status not found next to the script"
        warn "Tray icons will stay on the Adwaita fallback. Extract the resources archive"
        warn "beside $0 and run the system step again."
        return 0
    fi

    log "Installing Platinum style status icons into NineIcons"
    for size in 16 32 48; do
        [ -d "${src}/${size}" ] || continue
        install -d "${ICON_THEME_DIR}/status/${size}"
        install -m 0644 "${src}/${size}"/*.png "${ICON_THEME_DIR}/status/${size}/"
        count=$((count + $(find "${src}/${size}" -name '*.png' | wc -l)))
    done
    log "Installed ${count} status icon files"

    # NineIcons already declares [status/16], [status/32] and [status/48] in its
    # index.theme, so no edit is needed. Warn if that ever stops being true.
    grep -q "^\[status/16\]" "${ICON_THEME_DIR}/index.theme" || \
        warn "index.theme has no [status/16] section, the icons will be ignored"
}

install_file_icons() {
    # Three things the file manager shows that NineIcons gets wrong:
    #
    # mimes    The names exist, but the artwork is from a modern set: a
    #          checkerboard page for octet-stream, an orange </> for html, a
    #          page and pencil for executables. application-x-sharedlib is
    #          missing altogether, which is why .so files showed up as a
    #          green Adwaita diamond.
    # devices  "computer" is a symlink to video-display, a flat black LCD
    #          monitor. That is the icon Thunar puts next to "Computer".
    # emblems  NineIcons has none, so the symbolic link, read-only and
    #          unreadable badges on files came from Adwaita.
    #
    # The replacements come at 16 and 32, the two sizes NineIcons itself
    # ships, so GTK scales them exactly as it scales the theme's own folders.
    local src="${RESOURCE_DIR}/icons"
    local ctx size f name dest count=0

    if [ ! -d "${src}/mimes/32" ]; then
        warn "resources/icons/mimes not found, file manager icons left alone"
        return 0
    fi

    log "Installing Platinum style file manager icons"
    for ctx in mimes devices emblems; do
        for size in 16 32; do
            [ -d "${src}/${ctx}/${size}" ] || continue
            install -d "${ICON_THEME_DIR}/${ctx}/${size}"
            for f in "${src}/${ctx}/${size}"/*.png; do
                [ -f "$f" ] || continue
                name=$(basename "$f")
                dest="${ICON_THEME_DIR}/${ctx}/${size}/${name}"
                # Keep a copy of real artwork that is about to be replaced.
                if [ -f "$dest" ] && [ ! -L "$dest" ] && [ ! -f "${dest}.orig" ]; then
                    cp -a "$dest" "${dest}.orig"
                fi
                # Many of these names are symlinks in NineIcons. Remove the
                # link first so the new file replaces the name itself and can
                # never be written through the link onto the shared target.
                rm -f "$dest"
                install -m 0644 "$f" "$dest"
                count=$((count + 1))
            done
        done
    done
    log "Installed ${count} file manager icon files"
}

install_icon_aliases() {
    # Tray applications look their icons up by name. nm-applet, for instance,
    # asks for nm-device-wired, which no icon theme here provides, so it lands
    # on Adwaita and looks nothing like the rest. Copying an existing Platinum
    # icon in under that name fixes it. aliases.txt is the whole table and is
    # meant to be extended by hand.
    local map="${RESOURCE_DIR}/icons/aliases.txt"
    local name source size src dst own made=0 unresolved=0 kept=0

    if [ ! -f "$map" ]; then
        warn "resources/icons/aliases.txt not found, tray icon names left alone"
        return 0
    fi

    log "Applying icon name aliases"
    while read -r name source _ || [ -n "$name" ]; do
        case "$name" in ""|"#"*) continue ;; esac
        [ -n "$source" ] || continue
        # An alias must only fill a gap. If NineIcons already has a working
        # picture under this name, the copy in status/ would be found first
        # and hide it. network-workgroup was such a case: the alias replaced
        # the theme's own network folder in the Thunar side pane.
        own=$(find "$ICON_THEME_DIR" -name "${name}.png" ! -path "*/status/*" \
                  ! -xtype l \( -type f -o -type l \) -print -quit 2>/dev/null)
        if [ -n "$own" ]; then
            kept=$((kept + 1))
            continue
        fi
        for size in 16 32 48; do
            src="${ICON_THEME_DIR}/status/${size}/${source}.png"
            dst="${ICON_THEME_DIR}/status/${size}/${name}.png"
            if [ -f "$src" ]; then
                install -m 0644 "$src" "$dst"
            else
                unresolved=$((unresolved + 1))
            fi
        done
        made=$((made + 1))
    done < "$map"

    log "Applied ${made} icon name aliases"
    [ "$kept" -eq 0 ] || \
        log "Skipped ${kept} aliases, NineIcons has its own icon under those names"
    [ "$unresolved" -eq 0 ] || \
        warn "${unresolved} alias entries pointed at an icon that does not exist"
}

install_ui_icons() {
    # NineIcons draws files, folders and many programs as classic pixel
    # icons, but its action icons, which is everything shown in menus and
    # context menus, are smooth modern artwork, and it has nothing under the
    # org.xfce.* names the Xfce programs ask for. resources/icons/ui holds
    # pixel drawings for those names, made by mkiconsui.py.
    local src="${RESOURCE_DIR}/icons/ui"
    local f rel dest size link name target count=0 linked=0

    if [ ! -d "$src" ]; then
        warn "resources/icons/ui not found, menu and settings icons left as they are"
        return 0
    fi

    log "Installing Platinum style menu, toolbar and settings icons"
    while IFS= read -r f; do
        rel=${f#"${src}/"}
        dest="${ICON_THEME_DIR}/${rel}"
        install -d "$(dirname "$dest")"
        # The name may be a link to a modern picture. Replace the link, do
        # not write through it.
        rm -f "${dest:?}"
        install -m 0644 "$f" "$dest"
        count=$((count + 1))
    done < <(find "$src" -type f -name '*.png' | sort)

    # The theme knows many action icons under several names, as links in
    # actions/24: gtk-copy, stock_copy and editcopy all lead to edit-copy.
    # Give the 16 and 32 pixel directories, which are new, the same names.
    for size in 16 32; do
        [ -d "${ICON_THEME_DIR}/actions/${size}" ] || continue
        while IFS= read -r link; do
            name=$(basename "$link")
            target=$(basename "$(readlink -f "$link")")
            [ "$target" != "$name" ] || continue
            [ -f "${ICON_THEME_DIR}/actions/${size}/${target}" ] || continue
            if [ -e "${ICON_THEME_DIR}/actions/${size}/${name}" ] || [ -L "${ICON_THEME_DIR}/actions/${size}/${name}" ]; then
                continue
            fi
            ln -s "$target" "${ICON_THEME_DIR}/actions/${size}/${name}"
            linked=$((linked + 1))
        done < <(find "${ICON_THEME_DIR}/actions/24" -maxdepth 1 -type l 2>/dev/null | sort)
    done

    # Programs, and GTK itself, also ask for these pictures under a
    # "-symbolic" name. NineIcons has no symbolic icons, so such a request
    # went on to the thin line drawings of Adwaita. A link under that name in
    # the selected theme is found first, exactly as the tray icons in status/
    # are. go-home and document-open are the theme's own pictures.
    local dir
    for size in 16 24 32; do
        dir="${ICON_THEME_DIR}/actions/${size}"
        [ -d "$dir" ] || continue
        while IFS= read -r name; do
            [ -e "${dir}/${name}.png" ] || continue
            if [ -e "${dir}/${name}-symbolic.png" ] || [ -L "${dir}/${name}-symbolic.png" ]; then
                continue
            fi
            ln -s "${name}.png" "${dir}/${name}-symbolic.png"
            linked=$((linked + 1))
        done < <({ find "${src}/actions/16" -maxdepth 1 -type f -name '*.png' -printf '%f\n' | sed -e 's/\.png$//'
                   printf '%s\n' go-home document-open; } | sort -u)
    done

    log "Installed ${count} icon files and ${linked} more names that lead to them"
}

install_app_aliases() {
    # The Xfce programs name their icons org.xfce.<program>. NineIcons was
    # drawn before that naming and has its classic picture under the older
    # name. app-aliases.txt says which picture stands in for which new name.
    # The picture is copied next to the original, in every size the theme
    # has it.
    local map="${RESOURCE_DIR}/icons/app-aliases.txt"
    local name source src dir found made=0 absent=0

    if [ ! -f "$map" ]; then
        warn "resources/icons/app-aliases.txt not found, program icon names left alone"
        return 0
    fi

    log "Giving the Xfce program names the classic icons of the theme"
    while read -r name source _ || [ -n "$name" ]; do
        case "$name" in ""|"#"*) continue ;; esac
        [ -n "$source" ] || continue
        found=0
        while IFS= read -r src; do
            dir=$(dirname "$src")
            rm -f "${dir:?}/${name:?}.png"
            install -m 0644 "$src" "${dir}/${name}.png"
            found=1
        done < <(find "$ICON_THEME_DIR" -name "${source}.png" ! -xtype l \
                     \( -type f -o -type l \) 2>/dev/null | sort)
        if [ "$found" -eq 1 ]; then
            made=$((made + 1))
        else
            absent=$((absent + 1))
        fi
    done < "$map"

    log "Applied ${made} program icon names"
    [ "$absent" -eq 0 ] || \
        warn "${absent} entries in app-aliases.txt name an icon the theme does not have"
}

install_action_icons() {
    # The Xfce logout dialog asks for xfsm-logout, xfsm-reboot and
    # xfsm-shutdown. NineIcons has those names, but only as symlinks into
    # actions/32, a directory the theme does not contain, so GTK paints its
    # image-missing placeholder instead. These are real 32 px replacements.
    local src="${RESOURCE_DIR}/icons"
    local ctx size

    if [ ! -d "${src}/actions/32" ]; then
        warn "resources/icons/actions not found, session icons left as they are"
        return 0
    fi

    log "Installing Platinum style session and power icons"
    for ctx in actions apps; do
        for size in 32 64; do
            [ -d "${src}/${ctx}/${size}" ] || continue
            install -d "${ICON_THEME_DIR}/${ctx}/${size}"
            # Keep a copy of anything real that is about to be replaced.
            local f name dest
            for f in "${src}/${ctx}/${size}"/*.png; do
                name=$(basename "$f")
                dest="${ICON_THEME_DIR}/${ctx}/${size}/${name}"
                if [ -f "$dest" ] && [ ! -L "$dest" ] && [ ! -f "${dest}.orig" ]; then
                    cp -a "$dest" "${dest}.orig"
                fi
                rm -f "$dest"
                install -m 0644 "$f" "$dest"
            done
        done
    done
}

find_icon_for_size() {
    # Print the path of an icon file called $1 that suits a theme directory
    # of nominal size $2, or nothing. GTK hands a fixed-size icon back at its
    # own pixel size unless the caller forces a size, so a link in a 16 or 24
    # directory must lead to a picture from a 16 or 24 directory, and a link
    # in a 32 directory to one from a 32 directory or larger. A 32 px picture
    # behind a 16 px name would come out twice as big as its neighbours.
    local name="$1" want="$2" f s

    case "$want" in ''|*[!0-9]*) return 0 ;; esac

    while IFS= read -r f; do
        s=$(basename "$(dirname "$f")")
        case "$s" in ''|*[!0-9]*) continue ;; esac
        if [ "$want" -le 24 ] && [ "$s" -le 24 ]; then
            printf '%s\n' "$f"
            return 0
        fi
        if [ "$want" -gt 24 ] && [ "$s" -gt 24 ]; then
            printf '%s\n' "$f"
            return 0
        fi
    done < <(find "$ICON_THEME_DIR" -name "$name" ! -xtype l \
                 \( -type f -o -type l \) 2>/dev/null | sort)
    return 0
}

repair_icon_symlinks() {
    # NineIcons ships 115 dangling symlinks. Most point into a size directory
    # the theme does not have, for example apps/16/help-browser.png to
    # ../../actions/16/help-contents.png while the picture really sits in
    # actions/24. Every such name renders as GTK's image-missing placeholder,
    # including common ones like document-open and help-browser.
    #
    # For each dangling link, look for the picture elsewhere in the theme:
    # first under the link's own name, then under the name it points at. Links
    # often chain (preferences-system to applications-system to a file), so
    # repeat until a pass repairs nothing. What still dangles after that has no
    # picture of a matching size in NineIcons and is removed, so GTK looks the
    # name up again (another size, then the fallback theme) instead of drawing
    # the placeholder.
    local link dir size target rel fixed=0 removed=0 changed=1 passes=0

    [ -d "$ICON_THEME_DIR" ] || return 0

    # A repaired link never dangles again, so this ends on its own once a
    # pass finds nothing to repair. The limit of six is only a backstop.
    while [ "$changed" -eq 1 ] && [ "$passes" -lt 6 ]; do
        passes=$((passes + 1))
        changed=0
        while IFS= read -r link; do
            [ -n "$link" ] || continue
            dir=$(dirname "$link")
            size=$(basename "$dir")
            target=$(find_icon_for_size "$(basename "$link")" "$size")
            if [ -z "$target" ]; then
                target=$(find_icon_for_size "$(basename "$(readlink "$link")")" "$size")
            fi
            [ -n "$target" ] || continue
            rel=$(realpath --relative-to="$dir" "$target")
            ln -sfn "$rel" "$link"
            fixed=$((fixed + 1))
            changed=1
        done < <(find "$ICON_THEME_DIR" -xtype l 2>/dev/null | sort)
    done

    while IFS= read -r link; do
        [ -n "$link" ] || continue
        rm -f "$link"
        removed=$((removed + 1))
    done < <(find "$ICON_THEME_DIR" -xtype l 2>/dev/null)

    log "Icon links: re-pointed ${fixed}, removed ${removed} with no picture of a matching size in the theme"
}

refresh_icon_cache() {
    # Runs after every icon change above, never before: a cache built half way
    # through would hide whatever is installed after it.
    #
    # The cache is only a lookup optimisation. gtk-update-icon-cache refuses to
    # build one for NineIcons ("the generated cache was invalid"), which is why
    # blue9 leaves that call commented out in its own build script. GTK falls
    # back to scanning the directories and resolves the icons either way, so a
    # failure here is not a problem. The failed attempt leaves its temporary
    # file behind, hence the cleanup.
    [ -d "$ICON_THEME_DIR" ] || return 0
    rm -f "${ICON_THEME_DIR}/icon-theme.cache"

    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        if gtk-update-icon-cache -f -q "${ICON_THEME_DIR}" >/dev/null 2>&1; then
            log "Rebuilt the NineIcons icon cache"
        else
            rm -f "${ICON_THEME_DIR}/.icon-theme.cache"
            log "No icon cache built for NineIcons, GTK will scan the directories instead"
        fi
    fi
}

install_fontconfig_fallback() {
    # Charcoal, Monaco and CaskaydiaMono contain no Korean or Japanese glyphs
    # at all, so without this rule fontconfig falls back to whatever the
    # system default CJK font is and the Mac OS 9 look breaks on CJK text.
    log "Installing the CJK fallback rule at $FONTCONF"
    install -d "$(dirname "$FONTCONF")"
    record_path "$FONTCONF"
    cat >"$FONTCONF" <<EOF
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
<fontconfig>
  <!-- Part one: the Mac OS 9 interface faces carry no CJK glyphs at all, so
       chain the pixel faces behind them.

       Three languages are matched for every interface face:

         ja  kana, and kanji when the session language is Japanese
         ko  hangul, and everything CJK when the session language is Korean
         xx  kanji in any other session. Pango tags a run whose script has no
             language of its own with "xx" (compute_derived_language in
             pango/itemize.c), and Han is such a script. Without this rule a
             Japanese file name on an English desktop came out with kana in
             ${JA_FONT} and kanji in ${CJK_SANS}.

       fontconfig adds the session language to every pattern as a weak extra
       value, so on a Korean desktop the ko rule also fires for kana and
       kanji. It is listed last because "append" inserts straight after the
       matched family: the last rule to fire ends up nearest to it and wins.

       Each chain is ONE edit holding several strings. Separate edit elements
       are each inserted right behind the family, which reverses their order.

       The binding is strong so that nothing another configuration file puts
       into the generic families can get in front of the chain. fonts-noto-cjk
       1:20230817 binds its own Chinese rules strongly, for one.

       Osaka, Seoul and AppleGothic are Apple's and cannot be shipped here. If
       you have put your own copies in ~/.local/share/fonts they win; if not,
       fontconfig skips the name and moves on to the free faces. -->
  <match target="pattern">
    <test name="family"><string>${UI_FONT}</string></test>
    <test name="lang" compare="contains"><string>xx</string></test>
    <edit name="family" mode="append" binding="strong">
      <string>Osaka</string>
      <string>${JA_FONT}</string>
      <string>Seoul</string>
      <string>AppleGothic</string>
      <string>${KO_FONT}</string>
    </edit>
  </match>
  <match target="pattern">
    <test name="family"><string>${UI_FONT}</string></test>
    <test name="lang" compare="contains"><string>ja</string></test>
    <edit name="family" mode="append" binding="strong">
      <string>Osaka</string>
      <string>${JA_FONT}</string>
      <string>Seoul</string>
      <string>AppleGothic</string>
      <string>${KO_FONT}</string>
    </edit>
  </match>
  <match target="pattern">
    <test name="family"><string>${UI_FONT}</string></test>
    <test name="lang" compare="contains"><string>ko</string></test>
    <edit name="family" mode="append" binding="strong">
      <string>Seoul</string>
      <string>AppleGothic</string>
      <string>${KO_FONT}</string>
      <string>Osaka</string>
      <string>${JA_FONT}</string>
    </edit>
  </match>

  <match target="pattern">
    <test name="family"><string>Monaco</string></test>
    <test name="lang" compare="contains"><string>xx</string></test>
    <edit name="family" mode="append" binding="strong">
      <string>${JA_FONT}</string>
      <string>${KO_MONO_FONT}</string>
    </edit>
  </match>
  <match target="pattern">
    <test name="family"><string>Monaco</string></test>
    <test name="lang" compare="contains"><string>ja</string></test>
    <edit name="family" mode="append" binding="strong">
      <string>${JA_FONT}</string>
      <string>${KO_MONO_FONT}</string>
    </edit>
  </match>
  <match target="pattern">
    <test name="family"><string>Monaco</string></test>
    <test name="lang" compare="contains"><string>ko</string></test>
    <edit name="family" mode="append" binding="strong">
      <string>${KO_MONO_FONT}</string>
      <string>${JA_FONT}</string>
    </edit>
  </match>

  <match target="pattern">
    <test name="family"><string>${MONO_FONT}</string></test>
    <test name="lang" compare="contains"><string>xx</string></test>
    <edit name="family" mode="append" binding="strong">
      <string>${JA_FONT}</string>
      <string>${KO_MONO_FONT}</string>
    </edit>
  </match>
  <match target="pattern">
    <test name="family"><string>${MONO_FONT}</string></test>
    <test name="lang" compare="contains"><string>ja</string></test>
    <edit name="family" mode="append" binding="strong">
      <string>${JA_FONT}</string>
      <string>${KO_MONO_FONT}</string>
    </edit>
  </match>
  <match target="pattern">
    <test name="family"><string>${MONO_FONT}</string></test>
    <test name="lang" compare="contains"><string>ko</string></test>
    <edit name="family" mode="append" binding="strong">
      <string>${KO_MONO_FONT}</string>
      <string>${JA_FONT}</string>
    </edit>
  </match>

  <!-- Part two: keep the pixel faces out of the generic families. Web pages
       and anything else asking for sans-serif, serif or monospace must land
       on a normal CJK face.

       fontconfig picks by what is installed, so this is not hypothetical.
       With Noto and WenQuanYi hidden, sans-serif:lang=ko resolved to
       ${KO_FONT} and serif:lang=ja to PixelMplus10, which is exactly what
       turned Japanese web pages into pixel text. If Noto CJK is missing these
       names are skipped, so ${CJK_SANS} is in the package list.

       These are weak on purpose. A font that is named in the list beats one
       that is not, which is all that is needed to stay ahead of the pixel
       faces. A strong binding would also put Noto in front of the Latin
       default, and fontconfig adds the session language to every pattern, so
       on a Japanese or Korean desktop every page would get its Latin text
       from Noto as well.

       The first three rules have no language test. They cover a page in any
       other language that happens to contain CJK text, an English page with
       a Japanese heading for example. -->
  <match target="pattern">
    <test name="family"><string>sans-serif</string></test>
    <edit name="family" mode="append"><string>Noto Sans CJK JP</string></edit>
  </match>
  <match target="pattern">
    <test name="family"><string>serif</string></test>
    <edit name="family" mode="append"><string>Noto Serif CJK JP</string></edit>
  </match>
  <match target="pattern">
    <test name="family"><string>monospace</string></test>
    <edit name="family" mode="append"><string>Noto Sans Mono CJK JP</string></edit>
  </match>

  <match target="pattern">
    <test name="family"><string>sans-serif</string></test>
    <test name="lang" compare="contains"><string>ja</string></test>
    <edit name="family" mode="prepend"><string>Noto Sans CJK JP</string></edit>
  </match>
  <match target="pattern">
    <test name="family"><string>sans-serif</string></test>
    <test name="lang" compare="contains"><string>ko</string></test>
    <edit name="family" mode="prepend"><string>Noto Sans CJK KR</string></edit>
  </match>
  <match target="pattern">
    <test name="family"><string>serif</string></test>
    <test name="lang" compare="contains"><string>ja</string></test>
    <edit name="family" mode="prepend"><string>Noto Serif CJK JP</string></edit>
  </match>
  <match target="pattern">
    <test name="family"><string>serif</string></test>
    <test name="lang" compare="contains"><string>ko</string></test>
    <edit name="family" mode="prepend"><string>Noto Serif CJK KR</string></edit>
  </match>
  <match target="pattern">
    <test name="family"><string>monospace</string></test>
    <test name="lang" compare="contains"><string>ja</string></test>
    <edit name="family" mode="prepend"><string>Noto Sans Mono CJK JP</string></edit>
  </match>
  <match target="pattern">
    <test name="family"><string>monospace</string></test>
    <test name="lang" compare="contains"><string>ko</string></test>
    <edit name="family" mode="prepend"><string>Noto Sans Mono CJK KR</string></edit>
  </match>

  <!-- Part three: stop the pixel faces from volunteering for other languages.

       Both families also contain Latin, and Galmuri a good deal more, so
       fontconfig lists them as supporting English, French, Russian and many
       others. Language support ranks above a weak family name. For a French
       page, where Noto CJK does not count as supporting the language, that
       put Galmuri ahead of Noto and into the handful of fonts a browser
       takes for sans-serif, and the Japanese text on that page came out in
       pixels again.

       Declaring only the language each face is here for removes them from
       that contest. Asking for them by name still works, which is all part
       one does. This is applied while the font cache is built, so it takes
       effect after fc-cache -f. -->
  <match target="scan">
    <test name="file" compare="contains"><string>${FONT_DIR}/PixelMplus</string></test>
    <edit name="lang" mode="assign"><langset><string>ja</string></langset></edit>
  </match>
  <match target="scan">
    <test name="file" compare="contains"><string>${FONT_DIR}/Galmuri</string></test>
    <edit name="lang" mode="assign"><langset><string>ko</string></langset></edit>
  </match>
</fontconfig>
EOF
}

install_fastfetch_theme() {
    # blue9 ships /usr/share/ublue-os/blue9.ansi plus a fastfetch config that
    # points at it. The config also calls /usr/libexec/ublue-image-info.sh,
    # which only exists on Universal Blue images, so that module is dropped.
    # Every other module of blue9's fastfetch.jsonc is here, in its order.
    log "Installing the blue9 fastfetch logo and config"
    cd "$WORKDIR"
    install -d "$ASSET_DIR"
    if ! download "$ANSI_LOGO_URL" blue9.ansi; then
        warn "Could not download blue9.ansi, leaving fastfetch alone"
        keep_record "$ASSET_DIR/blue9.ansi"
        keep_record "$FASTFETCH_CONF"
        return 0
    fi
    install -m 0644 blue9.ansi "$ASSET_DIR/blue9.ansi"
    record_path "$ASSET_DIR/blue9.ansi"

    install -d "$(dirname "$FASTFETCH_CONF")"
    # A system-wide fastfetch config that is not this script's own is kept,
    # once, so that uninstall can put it back.
    if [ -f "$FASTFETCH_CONF" ] && [ ! -e "${FASTFETCH_CONF}.blue9-remaster-orig" ] \
       && ! grep -qF "${ASSET_DIR}/blue9.ansi" "$FASTFETCH_CONF"; then
        cp -a "$FASTFETCH_CONF" "${FASTFETCH_CONF}.blue9-remaster-orig"
    fi
    record_path "$FASTFETCH_CONF"
    cat >"$FASTFETCH_CONF" <<EOF
{
  "\$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
  "logo": {
    "type": "file",
    "source": "${ASSET_DIR}/blue9.ansi",
    "color": { "1": "94", "2": "95", "3": "91", "4": "97" }
  },
  "display": {
    "separator": "  ",
    "color": { "keys": "38;2;87;160;198" }
  },
  "modules": [
    { "type": "title", "key": "",
      "color": { "user": "38;2;87;160;198", "at": "white", "host": "bright_green" } },
    "break",
    { "type": "os", "key": "󰣛", "format": "{pretty-name}" },
    { "type": "kernel", "key": "", "format": "{1} {2}" },
    { "type": "uptime", "key": "󰅐" },
    { "type": "command", "key": "󰔠", "shell": "/bin/bash",
      "text": "date -d\$(ls -alct / --time-style=full-iso|tail -1|awk '{print \$6}') +'Forged on %b %d %G'" },
    "break",
    { "type": "host", "key": "󰾰" },
    { "type": "cpu", "key": "󰻠" },
    { "type": "gpu", "key": "󰍛" },
    { "type": "memory", "key": "󰧑" },
    { "type": "disk", "key": "" },
    { "type": "display", "key": "󰍹" },
    { "type": "battery", "key": "" },
    { "type": "gamepad", "key": "󰖺" },
    "break",
    { "type": "de", "key": "󰕮" },
    { "type": "wm", "key": "" },
    { "type": "shell", "key": "" },
    { "type": "terminal", "key": "" },
    { "type": "packages", "key": "󰏖" },
    "break",
    { "type": "colors", "paddingLeft": 2 }
  ]
}
EOF
    log "fastfetch config written to $FASTFETCH_CONF"
}

install_panel_layout() {
    log "Installing the Blue9 xfce4-panel layout"
    cd "$WORKDIR"
    download "$PANEL_CONFIG_URL" config.txt || die "Could not download the panel layout"
    grep -q "^/configver" config.txt || die "Downloaded panel layout does not look like an xfconf dump"
    install -d "$(dirname "$PANEL_LAYOUT")"
    tar cjf "$PANEL_LAYOUT" config.txt
    record_path "$PANEL_LAYOUT"
}

install_control_strip() {
    # Mac OS 9 had no dock. It had the Control Strip, a small collapsible
    # palette pinned to the bottom left, and the Application Switcher, a
    # tear-off palette listing running programs. blue9 ships neither, so this
    # builds a second panel layout that adds both. It is a deliberate addition
    # beyond blue9, kept in its own layout file so the plain blue9 one stays
    # untouched and you can switch back at any time.
    local src="${RESOURCE_DIR}/panel"

    if [ ! -f "${src}/config.txt" ]; then
        warn "resources/panel not found, skipping the Control Strip layout"
        keep_record "$STRIP_TOGGLE"
        keep_record "$STRIP_LAYOUT"
        return 0
    fi

    log "Installing the Control Strip toggle helper"
    install -d "$(dirname "$STRIP_TOGGLE")"
    install -m 0755 "${RESOURCE_DIR}/bin/blue9-remaster-strip-toggle" "$STRIP_TOGGLE"
    record_path "$STRIP_TOGGLE"

    # xfce4-panel-profiles validates every launcher before applying a layout:
    # panelconfig.py check_exec() runs find_program_in_path() on the Exec line
    # and, if it misses, drops the whole plugin from the layout without saying
    # so. Check here instead of letting a module vanish silently.
    local desktop exec_line prog line
    for desktop in "${src}"/launcher-*/*.desktop; do
        [ -f "$desktop" ] || continue
        # Read the first Exec line without a pipe. "sed ... | head -1" makes
        # head exit early, sed dies on SIGPIPE and pipefail turns the whole
        # assignment into a failure, which set -e then aborts on. Verified: the
        # same construct exits 141 as soon as the input is larger than a pipe
        # buffer.
        exec_line=""
        while IFS= read -r line || [ -n "$line" ]; do
            case "$line" in
                Exec=*) exec_line=${line#Exec=}; break ;;
            esac
        done < "$desktop"
        prog=${exec_line%% *}
        if [ -n "$prog" ] && ! command -v "$prog" >/dev/null 2>&1 && [ ! -x "$prog" ]; then
            warn "$(basename "$desktop") runs '${prog}', which is not installed."
            warn "xfce4-panel-profiles will drop that module from the strip."
        fi
    done

    log "Building the Control Strip panel layout"
    install -d "$(dirname "$STRIP_LAYOUT")"
    # xfce4-panel-profiles expects config.txt at the archive root and each
    # launcher's desktop file under launcher-<plugin id>/, see panelconfig.py.
    ( cd "$src" && tar cjf "$STRIP_LAYOUT" config.txt launcher-*/ )
    record_path "$STRIP_LAYOUT"
    log "Control Strip layout written to $STRIP_LAYOUT"
}

install_session_helpers() {
    # Three things that have to start with every Xfce session. All are
    # plain autostart entries, so "Session and Startup" lists them and can
    # switch them off.
    local src="${RESOURCE_DIR}/bin/blue9-remaster-menu-left"
    local desktop_src="${RESOURCE_DIR}/bin/blue9-remaster-desktop-menu"

    if [ ! -f "$src" ] || [ ! -f "$desktop_src" ]; then
        warn "resources/bin/blue9-remaster-menu-left or blue9-remaster-desktop-menu not found, session helpers skipped"
        keep_record "$MENU_LEFT"
        keep_record "$MENU_LEFT_AUTOSTART"
        keep_record "$DESKTOP_MENU"
        keep_record "$DESKTOP_MENU_AUTOSTART"
        keep_record "$SUPER_KEY_AUTOSTART"
        return 0
    fi

    log "Installing the session helpers (menu alignment, Desktop menu, Super key)"
    install -d "$(dirname "$MENU_LEFT")" "$AUTOSTART_DIR"
    install -m 0755 "$src" "$MENU_LEFT"
    record_path "$MENU_LEFT"
    install -m 0755 "$desktop_src" "$DESKTOP_MENU"
    record_path "$DESKTOP_MENU"

    cat >"$DESKTOP_MENU_AUTOSTART" <<EOF
[Desktop Entry]
Type=Application
Name=blue9-remaster Desktop menu
Comment=Keep the Desktop menu in the global menu after a click on the desktop
Exec=${DESKTOP_MENU}
TryExec=${DESKTOP_MENU}
OnlyShowIn=XFCE;
NoDisplay=true
EOF
    record_path "$DESKTOP_MENU_AUTOSTART"

    cat >"$MENU_LEFT_AUTOSTART" <<EOF
[Desktop Entry]
Type=Application
Name=blue9-remaster menu alignment
Comment=Keep the global menu at the left end of the panel
Exec=${MENU_LEFT}
TryExec=${MENU_LEFT}
OnlyShowIn=XFCE;
NoDisplay=true
EOF
    record_path "$MENU_LEFT_AUTOSTART"

    # TryExec makes the session skip the entry where xcape is not installed.
    cat >"$SUPER_KEY_AUTOSTART" <<EOF
[Desktop Entry]
Type=Application
Name=blue9-remaster Super key
Comment=A tap on the Super key opens the Application Finder
Exec=xcape -e "${SUPER_KEY_MAP}"
TryExec=xcape
OnlyShowIn=XFCE;
NoDisplay=true
EOF
    record_path "$SUPER_KEY_AUTOSTART"
}

greeter_conf_is_ours() {
    [ -f "$GREETER_CONF" ] && \
        grep -qF "background=/usr/share/backgrounds/Platinum9/greeter.png" "$GREETER_CONF"
}

configure_greeter() {
    local orig="${GREETER_CONF}.blue9-remaster-orig" old

    if [ ! -d /etc/lightdm ]; then
        warn "LightDM is not installed, skipping greeter configuration"
        return 0
    fi
    log "Configuring the LightDM GTK greeter"

    # Keep the configuration that was there before this script, once, under a
    # fixed name. Uninstall restores it. Earlier versions made a new
    # timestamped .bak copy on every run instead, so after a few runs most of
    # those copies were of this script's own file. The oldest one is the real
    # original and is adopted here.
    if [ ! -e "$orig" ]; then
        while IFS= read -r old; do
            [ -n "$old" ] || continue
            if ! grep -qF "background=/usr/share/backgrounds/Platinum9/greeter.png" "$old"; then
                cp -a "$old" "$orig"
            fi
            break
        done < <(find /etc/lightdm -maxdepth 1 -name 'lightdm-gtk-greeter.conf.bak.*' 2>/dev/null | sort)
    fi
    if [ ! -e "$orig" ] && [ -f "$GREETER_CONF" ] && ! greeter_conf_is_ours; then
        cp -a "$GREETER_CONF" "$orig"
    fi

    cat >"$GREETER_CONF" <<'EOF'
[greeter]
background=/usr/share/backgrounds/Platinum9/greeter.png
theme-name = Mac-OS-9
icon-theme-name = NineIcons
font-name=Charcoal 9
hide-user-image = true
position = 50%,center -60%,center
user-background = false
EOF
}

grub_cmdline() {
    # The kernel arguments as grub-mkconfig will see them: /etc/default/grub
    # first, then the drop-in files.
    (
        set +eu
        GRUB_CMDLINE_LINUX=""
        GRUB_CMDLINE_LINUX_DEFAULT=""
        if [ -f "$GRUB_DEFAULTS" ]; then
            # shellcheck source=/dev/null
            . "$GRUB_DEFAULTS"
        fi
        for dropin in "$GRUB_DROPIN_DIR"/*.cfg; do
            if [ -e "$dropin" ]; then
                # shellcheck source=/dev/null
                . "$dropin"
            fi
        done
        printf '%s %s\n' "$GRUB_CMDLINE_LINUX" "$GRUB_CMDLINE_LINUX_DEFAULT"
    ) 2>/dev/null
}

has_splash_arg() {
    case " $1 " in
        *" splash "*) return 0 ;;
    esac
    return 1
}

splash_dropin_is_ours() {
    [ -f "$SPLASH_DROPIN" ] && grep -qF "$SPLASH_MARK" "$SPLASH_DROPIN"
}

run_update_grub() {
    # update-grub is a wrapper that looks for grub-mkconfig in PATH, and root
    # reached through a plain "su" on Debian has no sbin directory there.
    local tool
    tool=$(sbin_tool update-grub)
    [ -n "$tool" ] || return 1
    PATH="/usr/sbin:/sbin:${PATH}" "$tool"
}

plan_kernel_splash() {
    # Plymouth draws the boot splash only when the kernel command line
    # contains "splash". A Debian installation does not set it, so the theme
    # is installed and selected and still never shown. Changing the kernel
    # command line is the user's decision. Ask once, at the start of the
    # system step so that the rest can run unattended, and remember the
    # answer for later runs. BLUE9_REMASTER_SPLASH=yes or =no answers in
    # advance and also changes an earlier answer.
    local mkconfig answer="" reply=""

    SPLASH_PLAN="none"
    case "${BLUE9_REMASTER_SPLASH:-}" in
        yes|no) answer="$BLUE9_REMASTER_SPLASH" ;;
        "") ;;
        *) die "BLUE9_REMASTER_SPLASH must be yes or no" ;;
    esac

    mkconfig=$(sbin_tool grub-mkconfig)
    if [ ! -f "$GRUB_DEFAULTS" ] || [ -z "$mkconfig" ] || [ -z "$(sbin_tool update-grub)" ]; then
        log "No GRUB configuration that update-grub manages, the kernel command line is left alone"
        return 0
    fi
    if ! grep -q 'default/grub\.d' "$mkconfig"; then
        log "This grub-mkconfig does not read ${GRUB_DROPIN_DIR}, the kernel command line is left alone"
        return 0
    fi

    if splash_dropin_is_ours; then
        if [ "$answer" = "no" ]; then
            SPLASH_PLAN="remove"
        else
            SPLASH_PLAN="keep"
        fi
        return 0
    fi
    if has_splash_arg "$(grub_cmdline)"; then
        log "The kernel command line already contains 'splash'"
        return 0
    fi

    if [ -z "$answer" ] && [ -f "$SPLASH_ANSWER" ]; then
        log "Kernel argument 'splash': answered '$(head -n 1 "$SPLASH_ANSWER")' in an earlier run, not asked again."
        log "To change it: sudo BLUE9_REMASTER_SPLASH=yes $(self_name) system"
        return 0
    fi
    if [ -z "$answer" ]; then
        if [ ! -t 0 ]; then
            log "Kernel argument 'splash': not asked, there is no terminal."
            log "To add it: sudo BLUE9_REMASTER_SPLASH=yes $(self_name) system"
            return 0
        fi
        echo
        echo "The boot splash is only shown when the kernel command line contains 'splash'."
        echo "This system does not set it. Adding it writes ${SPLASH_DROPIN}"
        echo "and runs update-grub. 'uninstall' removes it again."
        read -r -p "Add 'splash' to the kernel command line? [y/N] " reply || reply=""
        case "$reply" in
            y|Y|yes|Yes|YES) answer="yes" ;;
            *) answer="no" ;;
        esac
    fi

    if [ "$answer" = "yes" ]; then
        SPLASH_PLAN="add"
    else
        SPLASH_PLAN="decline"
    fi
}

apply_kernel_splash() {
    # Carry out what plan_kernel_splash decided.
    case "$SPLASH_PLAN" in
        add)
            install -d "$GRUB_DROPIN_DIR" "$ASSET_DIR"
            cat >"$SPLASH_DROPIN" <<EOF
${SPLASH_MARK}. Plymouth shows the boot splash only with "splash".
# "blue9-remaster uninstall" removes this file.
GRUB_CMDLINE_LINUX_DEFAULT="\${GRUB_CMDLINE_LINUX_DEFAULT} splash"
EOF
            chmod 0644 "$SPLASH_DROPIN"
            log "Wrote ${SPLASH_DROPIN}, running update-grub"
            if ! run_update_grub; then
                rm -f "${SPLASH_DROPIN:?}"
                warn "update-grub failed. ${SPLASH_DROPIN} was removed again and the kernel command line is unchanged."
                return 0
            fi
            printf 'yes\n' >"$SPLASH_ANSWER"
            log "[OK] 'splash' is on the kernel command line from the next boot on."
            ;;
        remove)
            install -d "$ASSET_DIR"
            rm -f "${SPLASH_DROPIN:?}"
            if ! owned_by_package "$GRUB_DROPIN_DIR"; then
                rmdir "$GRUB_DROPIN_DIR" 2>/dev/null || true
            fi
            log "Removed ${SPLASH_DROPIN}, running update-grub"
            run_update_grub || warn "update-grub failed, run it yourself before rebooting"
            printf 'no\n' >"$SPLASH_ANSWER"
            ;;
        decline)
            install -d "$ASSET_DIR"
            printf 'no\n' >"$SPLASH_ANSWER"
            log "The kernel command line is left as it is, so the boot splash will not be shown."
            log "To add 'splash' later: sudo BLUE9_REMASTER_SPLASH=yes $(self_name) system"
            ;;
        keep)
            log "Kernel argument 'splash' is set through ${SPLASH_DROPIN}"
            ;;
    esac
}

remove_kernel_splash() {
    # Uninstall: take the drop-in away again and regenerate the GRUB
    # configuration. A "splash" that somebody else configured is not touched.
    splash_dropin_is_ours || return 0
    rm -f "${SPLASH_DROPIN:?}"
    if ! owned_by_package "$GRUB_DROPIN_DIR"; then
        rmdir "$GRUB_DROPIN_DIR" 2>/dev/null || true
    fi
    if [ -n "$(sbin_tool update-grub)" ]; then
        log "Removed ${SPLASH_DROPIN}, running update-grub"
        run_update_grub || warn "update-grub failed, run it yourself before rebooting"
    else
        warn "Removed ${SPLASH_DROPIN}, but update-grub was not found. Regenerate the GRUB configuration yourself."
    fi
}

apply_plymouth_theme() {
    local theme_file="/usr/share/plymouth/themes/${PLYMOUTH_THEME}/${PLYMOUTH_THEME}.plymouth"

    if [ ! -f "$theme_file" ]; then
        warn "Plymouth theme file $theme_file missing, skipping boot splash"
        return 0
    fi

    local tool previous
    tool=$(sbin_tool plymouth-set-default-theme)
    if [ -n "$tool" ]; then
        # Remember, once, what was selected before, so uninstall can put it back.
        previous=$("$tool" 2>/dev/null || true)
        if [ "$previous" != "$PLYMOUTH_THEME" ] && [ ! -e "$PLYMOUTH_PREVIOUS" ]; then
            install -d "$ASSET_DIR"
            printf '%s\n' "$previous" >"$PLYMOUTH_PREVIOUS"
        fi
        log "Setting the ${PLYMOUTH_THEME} Plymouth theme via plymouth-set-default-theme"
        "$tool" "$PLYMOUTH_THEME" -R || \
            warn "plymouth-set-default-theme failed, boot splash left unchanged"
        return 0
    fi

    if command -v update-alternatives >/dev/null 2>&1 && [ -d /usr/share/plymouth/themes ]; then
        # This is what the distribution's own plymouth-theme-* postinst does.
        log "Registering the ${PLYMOUTH_THEME} Plymouth theme with update-alternatives"
        update-alternatives --install \
            /usr/share/plymouth/themes/default.plymouth default.plymouth \
            "$theme_file" 200 || { warn "update-alternatives --install failed"; return 0; }
        update-alternatives --set default.plymouth "$theme_file" || \
            warn "update-alternatives --set failed"
        rebuild_initramfs
        return 0
    fi

    warn "No supported way to set the Plymouth theme on this system, skipping"
}

install_toolkit() {
    # Keep a root-owned copy of this script and its resources on the machine
    # and link it into PATH. That is what "blue9-remaster update" and
    # "blue9-remaster uninstall" run later, long after the folder the release was
    # unpacked in is gone.
    local staging="${TOOLKIT_DIR}.new"

    if [ "$SCRIPT_DIR" = "$TOOLKIT_DIR" ]; then
        log "Running from the installed copy in $TOOLKIT_DIR"
    else
        log "Installing this script as $(basename "$LAUNCHER")"
        rm -rf "$staging"
        install -d "$staging"
        install -m 0755 "$SCRIPT_PATH" "${staging}/blue9-remaster.sh"
        if [ -d "$RESOURCE_DIR" ]; then
            # Plain -R, not -a: the copy must belong to root even when the
            # release was unpacked by an ordinary user. A script that root
            # runs must not stay writable by that user.
            cp -R "$RESOURCE_DIR" "${staging}/resources"
        fi
        chown -R root:root "$staging"
        chmod -R go-w "$staging"
        # Replace the directory in one step. If this run was started by the
        # old copy's "update", that copy is still open in its own shell and
        # stays readable there until it exits.
        rm -rf "$TOOLKIT_DIR"
        mv "$staging" "$TOOLKIT_DIR"
    fi
    record_path "$TOOLKIT_DIR"

    install -d "$(dirname "$LAUNCHER")"
    ln -sfn "${TOOLKIT_DIR}/blue9-remaster.sh" "$LAUNCHER"
    record_path "$LAUNCHER"
}

finish_manifest() {
    # Close the list of what this run installed, and remove what an earlier
    # version installed that this one no longer does.
    local path

    sort -u "$MANIFEST_NEW" -o "$MANIFEST_NEW"

    if [ -f "$MANIFEST" ]; then
        while IFS= read -r path; do
            [ -n "$path" ] || continue
            if ! grep -qxF "$path" "$MANIFEST_NEW"; then
                if remove_recorded_path "$path"; then
                    log "Removed $path, which this version no longer installs"
                fi
            fi
        done <"$MANIFEST"
    fi

    install -d "$ASSET_DIR"
    install -m 0644 "$MANIFEST_NEW" "$MANIFEST"
    printf '%s\n' "$VERSION" >"$VERSION_STAMP"
    chmod 0644 "$VERSION_STAMP"
}

run_system() {
    [ "$(id -u)" -eq 0 ] || die "The system step must be run as root."
    WORKDIR=$(mktemp -d /tmp/blue9-remaster.XXXXXX)
    trap 'rm -rf "$WORKDIR"' EXIT
    MANIFEST_NEW="${WORKDIR}/manifest"
    : >"$MANIFEST_NEW"

    # "$1" is "from-update" when the update command started this run. It then
    # applies the settings itself, so the hint to do that is left out.
    local caller="${1:-}" previous
    previous=$(installed_version)
    # Copies from before version numbers existed left no stamp. The theme
    # being there already still makes this an update, not a first install.
    if [ -z "$previous" ] && [ -d "$ICON_THEME_DIR" ]; then
        previous="an unversioned copy"
    fi

    # The questions of this step come first, before the long part.
    plan_kernel_splash
    plan_blue9_programs

    case "$(detect_distro)" in
        fedora) install_packages_fedora ;;
        debian) install_packages_debian ;;
    esac
    install_blue9_programs

    install_platinum_wm_theme
    install_platinum9
    make_greeter_background
    install_gtk_theme
    install_nerd_font
    install_cjk_fonts
    install_fontconfig_fallback
    install_status_icons
    install_ui_icons
    install_action_icons
    install_file_icons
    install_icon_aliases
    install_app_aliases
    repair_icon_symlinks
    refresh_icon_cache
    install_fastfetch_theme
    install_panel_layout
    install_control_strip
    install_session_helpers
    configure_greeter
    apply_plymouth_theme
    install_toolkit
    apply_kernel_splash
    save_programs_answer
    finish_manifest

    fc-cache -f >/dev/null
    if [ -n "$previous" ] && [ "$previous" != "$VERSION" ]; then
        log "[OK] System step finished. Updated from ${previous} to ${VERSION}."
        if [ "$caller" != "from-update" ]; then
            log "As your own user, apply any new desktop settings with: $(self_name) settings"
        fi
        log "Log out and log back in so running programs pick up the new files."
    elif [ -n "$previous" ]; then
        log "[OK] System step finished. Version ${VERSION} was installed again."
    else
        log "[OK] System step finished. Version ${VERSION} is installed."
        log "Log out and log back in, then run this as your own user, without sudo: $(self_name) user"
        log "The log out matters. Running apps cached the font list before the fonts existed."
    fi
}

# -------------------------------------------------------------- user stage --

list_monitor_names() {
    # xfdesktop keys wallpapers by monitor NAME, for example
    # /backdrop/screen0/monitorVirtual-1/workspace0/last-image
    # Take the names from xrandr, fall back to whatever xfconf already has,
    # and finally to the legacy numeric form.
    local names=""

    if command -v xrandr >/dev/null 2>&1; then
        names=$(xrandr --listmonitors 2>/dev/null | awk 'NR > 1 { print $NF }' || true)
    fi

    if [ -z "$names" ]; then
        names=$(xfconf-query -c xfce4-desktop -l 2>/dev/null |
                sed -n 's|^/backdrop/screen0/monitor\([^/]*\)/.*|\1|p' | sort -u || true)
    fi

    if [ -z "$names" ]; then
        names="0"
    fi

    printf '%s\n' "$names"
}

set_wallpapers() {
    local -a images=(
        "/usr/share/backgrounds/Platinum9/Finder/OS9_Default.png"
        "/usr/share/backgrounds/Platinum9/Finder/OS8_Default.png"
        "/usr/share/backgrounds/Platinum9/Finder/CD_OS8.png"
        "/usr/share/backgrounds/Platinum9/Finder/CD_OS9.png"
    )
    local monitor ws base image absent=0

    for image in "${images[@]}"; do
        [ -f "$image" ] || { warn "Wallpaper missing: $image"; absent=1; }
    done
    [ "$absent" -eq 0 ] || { warn "Run the system step first"; return 0; }

    log "Allowing a different wallpaper per workspace"
    xfconf-query --create -c xfce4-desktop -p /backdrop/single-workspace-mode \
        --type bool --set false

    while IFS= read -r monitor; do
        [ -n "$monitor" ] || continue
        log "Setting wallpapers for monitor '$monitor'"
        for ws in 0 1 2 3; do
            base="/backdrop/screen0/monitor${monitor}/workspace${ws}"
            image="${images[$ws]}"
            # color-style 0 = solid colour, image-style 2 = tiled
            xfconf-query --create -c xfce4-desktop -p "${base}/color-style" --type int --set 0
            xfconf-query --create -c xfce4-desktop -p "${base}/image-style" --type int --set 2
            xfconf-query --create -c xfce4-desktop -p "${base}/last-image" --type string --set "$image"
        done
    done < <(list_monitor_names)

    # "xfdesktop --reload" only signals an instance that is already running.
    # With none running it becomes the desktop itself and never returns, which
    # left this script hanging in a session without xfdesktop. The timeout is
    # a second line of defence for the same reason.
    if command -v xfdesktop >/dev/null 2>&1; then
        if pgrep -u "$(id -u)" -x xfdesktop >/dev/null 2>&1; then
            timeout 20 xfdesktop --reload >/dev/null 2>&1 || true
        else
            log "xfdesktop is not running, the wallpapers apply the next time it starts"
        fi
    fi
}

panel_backup_path() {
    # A name with a one-second timestamp is not unique enough: "user" and
    # "strip" run back to back land in the same second, and the second backup
    # would overwrite the first, which is the one holding the original layout.
    local base path n=1

    base="$HOME/xfce4-panel-backup-$(date +%Y%m%d%H%M%S)"
    path="${base}.tar.bz2"
    while [ -e "$path" ]; do
        n=$((n + 1))
        path="${base}-${n}.tar.bz2"
    done
    printf '%s\n' "$path"
}

user_settings() {
    # Every desktop setting this script applies, one per line, as
    # channel|property|type|value. "user", "settings" and "update" write the
    # list, "uninstall" resets it and "verify" prints it. A release that needs
    # one more setting adds one line here and nothing else.
    #
    # ShellShowsMenubar, ShellShowsAppmenu and Modules are exactly what the
    # distribution's own xfce4-appmenu-plugin-enable script sets.
    #
    # Xft: blue9 does not set these, but its screenshots render with greyscale
    # antialiasing while a stock Debian session often ends up on RGB subpixel
    # rendering. Measured on the two screenshots: 1.2 percent of the blue9
    # panel pixels carry colour fringing against 7.7 percent here, which is
    # what makes the same Charcoal text look modern and soft. "none" is also
    # what Debian ships in
    # /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml.
    #
    # font-use-system must be false, otherwise xfce4-terminal ignores
    # font-name and uses Gtk/MonospaceFontName instead.
    #
    # misc-symbolic-icons-in-toolbar: Thunar 4.20 asks for symbolic icon names
    # in its toolbar by default (TRUE in thunar-preferences.c), for example
    # go-previous-symbolic. NineIcons has no symbolic icons and GTK prefers a
    # symbolic icon from an inherited theme over a regular one from the
    # selected theme, so the toolbar showed Adwaita's thin line arrows. With
    # the preference off Thunar asks for go-previous, go-next, go-up and
    # go-home, which NineIcons does have, as in the blue9 screenshot. Thunar
    # 4.18 has no such preference and ignores the key.
    #
    # wrap_windows and tile_on_move: dragging a window to the left or right
    # screen edge makes it fill that half, the top edge maximises it and a
    # corner gives a quarter. xfwm4 has this built in and tile_on_move is on
    # by default, but clientMoveTile() in src/moveresize.c returns at once
    # while wrap_windows is on ("We cannot tile windows if wrapping is
    # enabled"), and wrap_windows is on by default too. With it on, dragging
    # to the edge carries the window to the next workspace instead.
    cat <<EOF
xsettings|/Gtk/ShellShowsMenubar|bool|true
xsettings|/Gtk/ShellShowsAppmenu|bool|true
xsettings|/Gtk/Modules|string|appmenu-gtk-module
xsettings|/Gtk/FontName|string|${UI_FONT} 10
xsettings|/Gtk/MonospaceFontName|string|${MONO_FONT} 11
xsettings|/Net/ThemeName|string|Mac-OS-9
xsettings|/Net/IconThemeName|string|NineIcons
xsettings|/Net/EnableEventSounds|bool|true
xsettings|/Net/EnableInputFeedbackSounds|bool|true
xsettings|/Xft/RGBA|string|none
xsettings|/Xft/HintStyle|string|hintfull
xsettings|/Xft/Antialias|int|1
xfwm4|/general/theme|string|Platinum
xfwm4|/general/title_font|string|${UI_FONT} 9
xfwm4|/general/show_dock_shadow|bool|false
xfwm4|/general/show_frame_shadow|bool|false
xfwm4|/general/show_popup_shadow|bool|false
xfwm4|/general/wrap_windows|bool|false
xfwm4|/general/tile_on_move|bool|true
xfce4-terminal|/font-use-system|bool|false
xfce4-terminal|/font-name|string|${MONO_FONT} 11
thunar|/misc-symbolic-icons-in-toolbar|bool|false
EOF
}

require_session() {
    # $1 is the name of the step, for the messages.
    if [ "$(id -u)" -eq 0 ]; then
        die "The $1 step changes the desktop of the user who runs it, so it stops for root. Run it as your own user, without sudo: $(self_name) $1"
    fi
    command -v xfconf-query >/dev/null 2>&1 || \
        die "xfconf-query not found. Run this inside an Xfce session."
    [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ] || \
        die "No display detected. Run this from inside the graphical session, not over plain SSH."
}

apply_user_settings() {
    local chan prop type value count=0

    # No pipe here on purpose. "fc-match ... | grep -q" can lose the race and
    # report failure through SIGPIPE plus pipefail, the same way the apt-cache
    # check did. Capture first, then test.
    local matched
    matched=$(fc-match "$UI_FONT" 2>/dev/null || true)
    if [[ "${matched,,}" != "${UI_FONT,,}"* ]]; then
        warn "fontconfig does not resolve '${UI_FONT}' yet. GTK will silently fall back"
        warn "to the default sans. Run the system step, then log out and back in."
    fi

    while IFS='|' read -r chan prop type value; do
        [ -n "$chan" ] || continue
        xfconf-query -c "$chan" -p "$prop" --create -t "$type" -s "$value"
        count=$((count + 1))
    done < <(user_settings)
    ensure_finder_shortcut
    start_session_helpers
    log "Applied ${count} desktop settings"
}

ensure_finder_shortcut() {
    # Alt+F2 opens the collapsed Application Finder in a stock Xfce, and a tap
    # on the Super key reaches it through xcape. The binding is only added
    # when it is missing and is never reset on uninstall: it is a default of
    # the desktop, not a setting of this theme.
    if ! xfconf-query -c xfce4-keyboard-shortcuts -p "$FINDER_SHORTCUT" >/dev/null 2>&1; then
        xfconf-query -c xfce4-keyboard-shortcuts -p "$FINDER_SHORTCUT" \
            --create -t string -s "$FINDER_COMMAND" || \
            warn "Could not bind Alt+F2 to the Application Finder"
    fi
}

super_key_pids() {
    # Process IDs of xcape started with exactly this script's key mapping.
    # xcape splits its argument in place, so a running one shows
    # "Super_L Alt_L F2" where it was started with "Super_L=Alt_L|F2".
    local pid cmd split="${SUPER_KEY_MAP//[=|]/ }"
    while IFS= read -r pid; do
        [ -r "/proc/${pid}/cmdline" ] || continue
        cmd=$(tr '\0' ' ' <"/proc/${pid}/cmdline")
        if [ "$cmd" = "xcape -e ${SUPER_KEY_MAP} " ] || [ "$cmd" = "xcape -e ${split} " ]; then
            printf '%s\n' "$pid"
        fi
    done < <(pgrep -u "$(id -u)" -x xcape 2>/dev/null || true)
}

start_session_helpers() {
    # What the autostart entries do at login, done now for this session.
    local helper
    for helper in "$MENU_LEFT" "$DESKTOP_MENU"; do
        if [ -x "$helper" ]; then
            setsid -f "$helper" >/dev/null 2>&1 </dev/null || \
                warn "Could not start $(basename "$helper")"
        fi
    done
    if command -v xcape >/dev/null 2>&1; then
        if [ -z "$(super_key_pids)" ]; then
            xcape -e "$SUPER_KEY_MAP" >/dev/null 2>&1 || warn "xcape could not be started"
        fi
    else
        warn "xcape is not installed. Alt+F2 opens the Application Finder, a tap on the Super key does not."
    fi
}

stop_session_helpers() {
    local pid
    pkill -u "$(id -u)" -f "bash ${MENU_LEFT}\$" 2>/dev/null || true
    pkill -u "$(id -u)" -f "bash ${DESKTOP_MENU}\$" 2>/dev/null || true
    while IFS= read -r pid; do
        [ -n "$pid" ] || continue
        kill "$pid" 2>/dev/null || true
    done < <(super_key_pids)
}

run_settings() {
    # The part of the user step that is safe to repeat after every update:
    # it writes the settings above and leaves the panel and the wallpapers,
    # which the user may have arranged differently since, alone.
    require_session "settings"
    apply_user_settings
    log "[OK] Settings applied. Panel layout and wallpapers were not touched."
}

run_user() {
    require_session "user"
    apply_user_settings

    if [ -f "$PANEL_LAYOUT" ]; then
        local backup
        backup=$(panel_backup_path)
        log "Backing up the current panel layout to $backup"
        xfce4-panel-profiles save "$backup" || warn "Panel backup failed, continuing"
        log "Loading the Blue9 panel layout"
        xfce4-panel-profiles load "$PANEL_LAYOUT" || warn "Panel layout load failed"
    else
        warn "Panel layout not found at $PANEL_LAYOUT, run the system step first"
    fi

    set_wallpapers

    log "[OK] User step finished. Log out and back in for the global menu to take effect."
    log "This is the plain blue9 layout: one menu bar, no dock and no window list."
    log "For a Mac OS 9 Control Strip and Application Switcher along the bottom, run:"
    log "    $(self_name) strip"
    log "To check what actually took effect, run:"
    log "    $(self_name) verify"
}

run_strip() {
    require_session "strip"
    [ -f "$STRIP_LAYOUT" ] || die "$STRIP_LAYOUT not found. Run the system step first."

    local backup
    backup=$(panel_backup_path)
    log "Backing up the current panel layout to $backup"
    xfce4-panel-profiles save "$backup" || warn "Panel backup failed, continuing"

    log "Loading the layout with the Control Strip"
    xfce4-panel-profiles load "$STRIP_LAYOUT" || die "Failed to load $STRIP_LAYOUT"
    start_session_helpers

    log "[OK] Control Strip added at the bottom left, Application Switcher at the bottom right."
    log "Click the ribbed tab at the right end of the strip to collapse it."
    log "To go back to the plain blue9 layout: xfce4-panel-profiles load $PANEL_LAYOUT"
}

# ----------------------------------------------------------------- version --

run_version() {
    local installed base latest

    installed=$(installed_version)
    show "this script" "$VERSION"
    show "installed" "${installed:-nothing recorded (run the system step)}"

    if ! base=$(release_base_url); then
        show "latest release" "unknown, RELEASE_REPO is not set in this script"
        return 0
    fi
    if latest=$(latest_version "$base"); then
        show "latest release" "$latest"
        if [ -n "$installed" ] && version_gt "$latest" "$installed"; then
            echo
            echo "An update is available. Run: $(self_name) update"
        fi
    else
        show "latest release" "could not be read from ${base}"
    fi
}

# ------------------------------------------------------------------ update --

run_update() {
    local base installed latest archive expected got top new_script

    base=$(release_base_url) || \
        die "RELEASE_REPO is not set in this script, so there is nowhere to fetch a release from."

    installed=$(installed_version)
    latest=$(latest_version "$base") || \
        die "Could not read the latest version from ${base}. Check the network and try again."
    log "Installed: ${installed:-nothing recorded}. Latest release: ${latest}."

    if [ "$installed" = "$latest" ]; then
        log "[OK] Already up to date."
        return 0
    fi
    if [ -n "$installed" ] && version_gt "$installed" "$latest"; then
        log "[OK] The installed version is newer than the latest release, nothing to do."
        return 0
    fi

    # Root is needed for the system step. Find out now, before downloading.
    local -a as_root=()
    if [ "$(id -u)" -ne 0 ]; then
        command -v sudo >/dev/null 2>&1 || \
            die "This needs root and sudo is not available. Run the same command as root, then run '$(self_name) settings' as your own user."
        as_root=(sudo)
    fi

    WORKDIR=$(mktemp -d /tmp/blue9-remaster-update.XXXXXX)
    trap 'rm -rf "$WORKDIR"' EXIT
    cd "$WORKDIR"

    # Both files come from the tag of the version just read, not from
    # "latest" again, so a release published in between cannot mix two
    # versions together.
    archive="blue9-remaster-${latest}.tar.gz"
    log "Downloading ${archive}"
    download "${base}/download/v${latest}/${archive}" "$archive" || \
        die "Could not download ${archive} from release v${latest}"
    download "${base}/download/v${latest}/SHA256SUMS" SHA256SUMS || \
        die "Could not download SHA256SUMS from release v${latest}"

    # The checksum catches a truncated or damaged download. It comes from the
    # same place as the archive, so it says nothing about who published it.
    expected=$(awk -v f="$archive" '$2 == f || $2 == "*" f { print $1 }' SHA256SUMS)
    [ -n "$expected" ] || die "SHA256SUMS has no entry for ${archive}"
    got=$(sha256sum "$archive" | awk '{ print $1 }')
    [ "$got" = "$expected" ] || \
        die "Checksum mismatch on ${archive}: expected ${expected}, got ${got}. Nothing was changed."
    log "Checksum OK"

    mkdir unpacked
    tar xzf "$archive" -C unpacked || die "Could not unpack ${archive}. Nothing was changed."
    top=$(find "${WORKDIR}/unpacked" -mindepth 1 -maxdepth 1 -type d -print -quit)
    new_script="${top}/blue9-remaster.sh"
    [ -n "$top" ] && [ -f "$new_script" ] || \
        die "${archive} does not contain blue9-remaster.sh. Nothing was changed."
    grep -qxF "VERSION=\"${latest}\"" "$new_script" || \
        die "${archive} does not contain version ${latest}. Nothing was changed."

    log "Running the system step of version ${latest}"
    "${as_root[@]}" bash "$new_script" system from-update || \
        die "The system step of version ${latest} failed. Fix the cause and run '$(self_name) update' again."

    if [ "$(id -u)" -ne 0 ] && command -v xfconf-query >/dev/null 2>&1 \
       && { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; }; then
        bash "$new_script" settings || warn "Applying the settings failed, run '$(self_name) settings' yourself"
    else
        log "Desktop settings were not touched. In your graphical session, as your own user, run: $(self_name) settings"
    fi

    log "[OK] Updated to ${latest}. Log out and log back in so running programs pick up the new files."
}

# --------------------------------------------------------------- uninstall --

uninstall_user() {
    local chan prop type value base backdrops image oldest="" backup line

    require_session "uninstall"

    log "Resetting the desktop settings this script applied"
    while IFS='|' read -r chan prop type value; do
        [ -n "$chan" ] || continue
        xfconf-query -c "$chan" -p "$prop" -r 2>/dev/null || true
    done < <(user_settings)

    # Only backdrops that still point at this theme's wallpapers are reset. A
    # wallpaper chosen by hand since then stays.
    backdrops=$(xfconf-query -c xfce4-desktop -l 2>/dev/null | grep -E "/last-image$" || true)
    if [ -n "$backdrops" ]; then
        while IFS= read -r prop; do
            image=$(xfconf-query -c xfce4-desktop -p "$prop" 2>/dev/null || true)
            case "$image" in
                /usr/share/backgrounds/Platinum9/*)
                    base=${prop%/last-image}
                    xfconf-query -c xfce4-desktop -p "${base}/last-image" -r 2>/dev/null || true
                    xfconf-query -c xfce4-desktop -p "${base}/image-style" -r 2>/dev/null || true
                    xfconf-query -c xfce4-desktop -p "${base}/color-style" -r 2>/dev/null || true
                    ;;
            esac
        done <<<"$backdrops"
    fi

    # The oldest panel backup is the layout from before this theme. Ordered
    # by modification time, not by name: two backups from the same second
    # differ only by a "-2" suffix, and that sorts before the plain name.
    while IFS= read -r line; do
        oldest=${line#* }
        break
    done < <(find "$HOME" -maxdepth 1 -name 'xfce4-panel-backup-*.tar.bz2' -printf '%T@ %p\n' 2>/dev/null | sort -n)

    if [ -n "$oldest" ] && command -v xfce4-panel-profiles >/dev/null 2>&1; then
        backup=$(panel_backup_path)
        log "Saving the current panel layout to $backup"
        xfce4-panel-profiles save "$backup" || warn "Panel backup failed, continuing"
        log "Restoring the panel layout from before the theme: $oldest"
        xfce4-panel-profiles load "$oldest" || warn "Could not load $oldest, the panel is unchanged"
    else
        log "No earlier panel backup found in $HOME, the panel layout is left as it is"
    fi

    if command -v xfdesktop >/dev/null 2>&1 && pgrep -u "$(id -u)" -x xfdesktop >/dev/null 2>&1; then
        timeout 20 xfdesktop --reload >/dev/null 2>&1 || true
    fi

    stop_session_helpers

    log "[OK] Settings for $(id -un) are back to the Xfce defaults."
}

uninstall_system() {
    local path theme_file orig tool removed=0

    [ -f "$MANIFEST" ] || \
        die "No install record at $MANIFEST. Run the system step of this version once, then uninstall."

    theme_file="/usr/share/plymouth/themes/${PLYMOUTH_THEME}/${PLYMOUTH_THEME}.plymouth"
    tool=$(sbin_tool plymouth-set-default-theme)
    if [ -n "$tool" ]; then
        restore_plymouth_theme "$tool"
    elif command -v update-alternatives >/dev/null 2>&1 && [ -f "$theme_file" ]; then
        log "Removing the ${PLYMOUTH_THEME} boot splash from update-alternatives"
        update-alternatives --remove default.plymouth "$theme_file" || \
            warn "update-alternatives --remove failed"
    fi
    remove_kernel_splash

    log "Removing the installed files"
    while IFS= read -r path; do
        [ -n "$path" ] || continue
        # The toolkit directory holds this running script. It goes last, with
        # the rest of ASSET_DIR.
        [ "$path" != "$TOOLKIT_DIR" ] || continue
        if remove_recorded_path "$path"; then
            removed=$((removed + 1))
        fi
    done <"$MANIFEST"
    rmdir /usr/share/themes/Platinum 2>/dev/null || true

    if [ -e "${FASTFETCH_CONF}.blue9-remaster-orig" ]; then
        mv "${FASTFETCH_CONF}.blue9-remaster-orig" "$FASTFETCH_CONF"
        log "Restored the earlier $FASTFETCH_CONF"
    else
        rmdir "$(dirname "$FASTFETCH_CONF")" 2>/dev/null || true
    fi

    orig="${GREETER_CONF}.blue9-remaster-orig"
    if [ -e "$orig" ]; then
        mv "$orig" "$GREETER_CONF"
        log "Restored the earlier $GREETER_CONF"
    elif greeter_conf_is_ours; then
        rm -f "$GREETER_CONF"
        log "Removed $GREETER_CONF, the greeter falls back to its defaults"
    fi

    # ASSET_DIR is a fixed path, checked once more before it is deleted.
    if [ "$ASSET_DIR" = "/usr/share/blue9-remaster" ] && [ -d "$ASSET_DIR" ]; then
        rm -rf "$ASSET_DIR"
    fi

    fc-cache -f >/dev/null 2>&1 || true
    tool=$(sbin_tool update-initramfs)
    if [ -n "$tool" ]; then
        "$tool" -u || warn "update-initramfs failed, run it yourself before rebooting"
    fi

    log "Removed ${removed} installed paths and the script itself."
    check_removed
    log "Packages installed by the system step were left in place."
    log "Desktop settings are stored per user. Another user who still sees a broken theme"
    log "can pick one under Settings > Appearance and Settings > Window Manager."
}

restore_plymouth_theme() {
    # $1 is plymouth-set-default-theme. Put back the boot splash that was
    # selected before the system step, or the default of the distribution if
    # that one is unknown or no longer installed. The initramfs is rebuilt at
    # the end of the uninstall. Where update-initramfs does not exist, -R
    # makes plymouth-set-default-theme rebuild it here.
    local tool="$1" current previous=""
    local -a rebuild=()

    current=$("$tool" 2>/dev/null || true)
    if [ "$current" != "$PLYMOUTH_THEME" ]; then
        log "The boot splash is set to '${current}', not to ${PLYMOUTH_THEME}. It is left as it is."
        return 0
    fi
    if [ -f "$PLYMOUTH_PREVIOUS" ]; then
        previous=$(head -n 1 "$PLYMOUTH_PREVIOUS")
    fi
    [ -n "$(sbin_tool update-initramfs)" ] || rebuild=(-R)
    if [ -n "$previous" ] && [ -f "/usr/share/plymouth/themes/${previous}/${previous}.plymouth" ]; then
        log "Setting the boot splash back to ${previous}"
        "$tool" "${rebuild[@]}" "$previous" || warn "Could not select the ${previous} boot splash"
    else
        log "Setting the boot splash back to the default of the distribution"
        "$tool" "${rebuild[@]}" --reset || warn "Could not reset the boot splash"
    fi
}

check_removed() {
    # Look at the system once more after the removal and say plainly whether
    # anything of the theme is left: files, the login screen, the boot splash.
    local p tool current left=0

    for p in "$ICON_THEME_DIR" /usr/share/themes/Mac-OS-9 "$PLATINUM_WM_DIR" \
             /usr/share/backgrounds/Platinum9 "/usr/share/plymouth/themes/${PLYMOUTH_THEME}" \
             "$FONT_DIR" "$FONTCONF" "$PANEL_LAYOUT" "$STRIP_LAYOUT" "$STRIP_TOGGLE" \
             "$MENU_LEFT" "$MENU_LEFT_AUTOSTART" "$DESKTOP_MENU" "$DESKTOP_MENU_AUTOSTART" \
             "$SUPER_KEY_AUTOSTART" "$LAUNCHER" "$ASSET_DIR"; do
        if [ -e "$p" ] || [ -L "$p" ]; then
            # A Platinum window theme that a package owns was never ours.
            if [ "$p" = "$PLATINUM_WM_DIR" ] && owned_by_package "$p"; then
                continue
            fi
            warn "Still there: $p"
            left=$((left + 1))
        fi
    done

    if [ -f "$GREETER_CONF" ] && grep -qE "Platinum9|Mac-OS-9|NineIcons|Charcoal" "$GREETER_CONF"; then
        warn "The login screen configuration still names the theme: $GREETER_CONF"
        left=$((left + 1))
    fi

    tool=$(sbin_tool plymouth-set-default-theme)
    if [ -n "$tool" ]; then
        current=$("$tool" 2>/dev/null || true)
    else
        current=$(readlink -f /usr/share/plymouth/themes/default.plymouth 2>/dev/null || true)
    fi
    case "$current" in
        *"${PLYMOUTH_THEME}"*)
            warn "The boot splash is still set to ${PLYMOUTH_THEME}"
            left=$((left + 1))
            ;;
    esac
    if splash_dropin_is_ours; then
        warn "Still there: $SPLASH_DROPIN"
        left=$((left + 1))
    fi

    if [ "$left" -eq 0 ]; then
        log "[OK] Checked after removal: no theme file, login screen setting or boot splash setting is left."
    else
        warn "${left} items of the theme are still on the system, listed above."
    fi
}

run_uninstall() {
    if [ "$(id -u)" -eq 0 ]; then
        uninstall_system
        return 0
    fi

    # Started by an ordinary user: that user's settings first, then the
    # files, so that one command removes everything. The second part needs
    # root and runs the installed copy of this script through sudo.
    uninstall_user

    if [ ! -f "$MANIFEST" ]; then
        log "No installed files are recorded at $MANIFEST, nothing else to remove."
        return 0
    fi
    if ! command -v sudo >/dev/null 2>&1; then
        warn "The installed files, the login screen and the boot splash are still in place."
        warn "sudo is not available. Finish as root with: $(self_name) uninstall"
        return 0
    fi
    log "Removing the installed files, the login screen theme and the boot splash (needs root)"
    if ! sudo bash "$SCRIPT_PATH" uninstall; then
        warn "The installed files, the login screen and the boot splash are still in place."
        warn "Finish with: sudo $(self_name) uninstall"
        return 1
    fi
}

# ------------------------------------------------------------------ verify --

run_verify() {
    local p f backdrops chan prop type value
    echo "=== version ==="
    show "this script" "$VERSION"
    show "installed" "$(installed_version)"
    echo
    echo "=== files ==="
    for p in \
        /usr/share/themes/Platinum/xfwm4/themerc \
        /usr/share/themes/Mac-OS-9/index.theme \
        /usr/share/icons/NineIcons/index.theme \
        /usr/share/backgrounds/Platinum9/Finder/OS9_Default.png \
        /usr/share/backgrounds/Platinum9/greeter.png \
        "$PANEL_LAYOUT" \
        "$STRIP_LAYOUT" \
        "$STRIP_TOGGLE" \
        "$FONTCONF" \
        "${ICON_THEME_DIR}/status/16/audio-volume-high-symbolic.png" \
        "${ICON_THEME_DIR}/actions/32/xfsm-shutdown.png" \
        "${ICON_THEME_DIR}/status/16/nm-device-wired.png" \
        "${ICON_THEME_DIR}/mimes/32/application-x-sharedlib.png" \
        "${ICON_THEME_DIR}/mimes/16/application-x-sharedlib.png" \
        "${ICON_THEME_DIR}/devices/16/computer.png" \
        "${ICON_THEME_DIR}/status/16/battery-level-50-symbolic.png" \
        "$ASSET_DIR/blue9.ansi" \
        "$FASTFETCH_CONF" \
        "${TOOLKIT_DIR}/blue9-remaster.sh" \
        "$LAUNCHER" \
        "$MANIFEST" \
        "/usr/share/plymouth/themes/${PLYMOUTH_THEME}/${PLYMOUTH_THEME}.plymouth"
    do
        if [ -e "$p" ]; then
            show "$(basename "$p")" "OK        $p"
        else
            show "$(basename "$p")" "MISSING   $p"
        fi
    done

    echo
    echo "=== fonts resolved by fontconfig ==="
    for f in "$UI_FONT" "Monaco" "$MONO_FONT" "$KO_FONT" "$JA_FONT"; do
        show "$f" "$(fc-match "$f" 2>/dev/null || echo 'fc-match failed')"
    done
    # Entry 1 of the sorted chain is always the Latin face itself. Entry 2 is
    # the face that actually renders Korean or Japanese characters. "xx" is
    # the language Pango uses for kanji on a desktop that is neither Japanese
    # nor Korean, so that line must name the same face as the ja line.
    echo "  -- interface text, must be the pixel fonts --"
    show "ja after ${UI_FONT}" "$(fc-match -s "${UI_FONT}:lang=ja" 2>/dev/null | sed -n 2p)"
    show "kanji (xx) after ${UI_FONT}" "$(fc-match -s "${UI_FONT}:lang=xx" 2>/dev/null | sed -n 2p)"
    show "ko after ${UI_FONT}" "$(fc-match -s "${UI_FONT}:lang=ko" 2>/dev/null | sed -n 2p)"
    show "ja after ${MONO_FONT}" "$(fc-match -s "${MONO_FONT}:lang=ja" 2>/dev/null | sed -n 2p)"
    show "kanji (xx) after ${MONO_FONT}" "$(fc-match -s "${MONO_FONT}:lang=xx" 2>/dev/null | sed -n 2p)"
    show "ko after ${MONO_FONT}" "$(fc-match -s "${MONO_FONT}:lang=ko" 2>/dev/null | sed -n 2p)"
    echo "  -- web content, must NOT be a pixel font --"
    show "sans-serif ja" "$(fc-match "sans-serif:lang=ja" 2>/dev/null)"
    show "sans-serif ko" "$(fc-match "sans-serif:lang=ko" 2>/dev/null)"
    show "serif ja" "$(fc-match "serif:lang=ja" 2>/dev/null)"
    show "serif ko" "$(fc-match "serif:lang=ko" 2>/dev/null)"
    show "monospace ja" "$(fc-match "monospace:lang=ja" 2>/dev/null)"
    show "monospace ko" "$(fc-match "monospace:lang=ko" 2>/dev/null)"

    echo
    echo "=== xfconf ==="
    if command -v xfconf-query >/dev/null 2>&1; then
        while IFS='|' read -r chan prop type value; do
            [ -n "$chan" ] || continue
            show "$chan $prop" "$(xfconf-query -c "$chan" -p "$prop" 2>/dev/null || echo '(unset)')"
        done < <(user_settings)
        show "xfce4-desktop /backdrop/single-workspace-mode" \
            "$(xfconf-query -c xfce4-desktop -p /backdrop/single-workspace-mode 2>/dev/null || echo '(unset)')"
        echo
        echo "=== backdrop properties ==="
        # The grep must not be the last stage of a bare pipeline. With no
        # backdrop properties yet it exits 1, and under "set -o pipefail" that
        # aborts the whole verify run before the sections below ever print.
        backdrops=$(xfconf-query -c xfce4-desktop -l 2>/dev/null |
                    grep -E "workspace[0-9]+/(last-image|image-style)$" || true)
        if [ -n "$backdrops" ]; then
            while IFS= read -r p; do
                show "${p##*/backdrop/}" "$(xfconf-query -c xfce4-desktop -p "$p" 2>/dev/null)"
            done <<<"$backdrops"
        else
            show "backdrop properties" "(none set yet)"
        fi
        echo
        echo "=== monitors seen by this script ==="
        list_monitor_names | sed 's/^/  /'
    else
        echo "  xfconf-query not available"
    fi

    echo
    echo "=== broken icon links in NineIcons ==="
    if [ -d "$ICON_THEME_DIR" ]; then
        show "dangling symlinks" "$(find "$ICON_THEME_DIR" -xtype l 2>/dev/null | wc -l)"
    fi

    echo
    echo "=== systray items ==="
    if command -v xfconf-query >/dev/null 2>&1; then
        show "known-items" "$(xfconf-query -c xfce4-panel -p /plugins/plugin-6/known-items 2>/dev/null | tr '\n' ' ' || echo '(none)')"
        show "known-legacy-items" "$(xfconf-query -c xfce4-panel -p /plugins/plugin-6/known-legacy-items 2>/dev/null | tr '\n' ' ' || echo '(none)')"
        show "hidden-items" "$(xfconf-query -c xfce4-panel -p /plugins/plugin-6/hidden-items 2>/dev/null | tr '\n' ' ' || echo '(none)')"
    fi

    echo
    echo "=== plymouth ==="
    show "theme directory" "$([ -d "/usr/share/plymouth/themes/${PLYMOUTH_THEME}" ] && echo present || echo MISSING)"
    show "script plugin" "$(find /usr/lib /usr/lib64 -name script.so -path '*plymouth*' -print -quit 2>/dev/null || echo 'not found')"
    local splash_tool
    splash_tool=$(sbin_tool plymouth-set-default-theme)
    if [ -n "$splash_tool" ]; then
        show "selected boot splash" "$("$splash_tool" 2>/dev/null || echo 'call failed') (plymouth-set-default-theme)"
        if [ -f "$PLYMOUTH_PREVIOUS" ]; then
            show "boot splash before" "$(head -n 1 "$PLYMOUTH_PREVIOUS")"
        fi
    elif command -v update-alternatives >/dev/null 2>&1; then
        local alt
        alt=$(update-alternatives --query default.plymouth 2>&1 || true)
        case "$alt" in
            *"Value: "*) show "default.plymouth" "$(printf '%s\n' "$alt" | sed -n 's/^Value: //p')" ;;
            *)           show "default.plymouth" "not registered -- $(printf '%s' "$alt" | head -c 90)" ;;
        esac
    fi
    if [ -r /proc/cmdline ]; then
        if has_splash_arg "$(cat /proc/cmdline)"; then
            show "kernel argument splash" "set for this boot"
        else
            show "kernel argument splash" "not set for this boot, the boot splash is not shown"
        fi
    fi
}

main() {
    case "${1:-}" in
        system)    run_system "${2:-}" ;;
        user)      run_user ;;
        strip)     run_strip ;;
        settings)  run_settings ;;
        verify)    run_verify ;;
        version)   run_version ;;
        update)    run_update ;;
        uninstall) run_uninstall ;;
        *)         die "Usage: $0 {system|user|strip|settings|verify|version|update|uninstall}" ;;
    esac
}

# The braces make bash read to the end of the file before anything runs.
# "update" replaces this file and "uninstall" deletes it while it is running.
{ main "$@"; exit $?; }
