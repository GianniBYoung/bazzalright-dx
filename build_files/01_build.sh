#!/bin/bash

set -ouex pipefail

### Install packages
# RPMfusion repos are available by default in ublue main images
# List of rpmfusion packages can be found here:
# https://mirrors.rpmfusion.org/mirrorlist?path=free/fedora/updates/39/x86_64/repoview/index.html&protocol=https&redirect=1

dnf5 install -y --refresh --enablerepo=terra vicinae

# Luciole file manager (Noctalia) from Terra, as a secondary to Nautilus.
# GNOME's mimeapps already keeps Nautilus as the folder default; drop Luciole's
# FileManager1 D-Bus service so "Show in Folder" keeps opening Nautilus too.
dnf5 install -y --enablerepo=terra luciole
rm /usr/share/dbus-1/services/dev.noctalia.luciole.FileManager1.service

# Umbriel compositor + Noctalia shell, as a second login session next to GNOME.
# Session defaults live in system_files/etc/xdg.
dnf5 install -y --enablerepo=terra umbriel noctalia
# Reuse GNOME's default apps in Umbriel; otherwise folders open in Disk Usage Analyzer.
ln -s gnome-mimeapps.list /usr/share/applications/umbriel-mimeapps.list

# Latest uupd from Terra (firmware updates) — base image may lag behind
dnf5 -y upgrade --enablerepo=terra uupd

# dnf5 -y copr enable ganto/lxc4
# dnf5 -y install incus
# dnf5 -y copr disable ganto/lxc4
dnf5 -y install virt-viewer erofs-utils

# Claude Desktop (community RPM repackaging of Anthropic's official Linux build)
curl -fsSL https://pkg.claude-desktop-debian.dev/rpm/claude-desktop-unofficial.repo \
    -o /etc/yum.repos.d/claude-desktop-unofficial.repo
dnf5 -y install claude-desktop-unofficial
rm -f /etc/yum.repos.d/claude-desktop-unofficial.repo

# Rex (Superlogical) — terminal multiplexer server/CLI; official signed RPM repo
cat > /etc/yum.repos.d/rex.repo <<'EOF'
[rex]
name=Rex (stable)
baseurl=https://pkgs.superlogical.com/rex/rpm/stable/$basearch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://pkgs.superlogical.com/rex/keys/rex.asc
EOF
dnf5 -y install rex
rm -f /etc/yum.repos.d/rex.repo

# systemctl enable incus.socket

# Enable the socket for on-demand start
# dnf5 -y copr enable scottames/ghostty
# dnf5 -y install ghostty
# dnf5 -y copr disable scottames/ghostty
# Use a COPR Example:

systemctl enable podman.socket podman-auto-update.timer

systemctl disable cups pcscd raid-check smartd

mkdir -p /usr/share/ublue-os/additional-justs

# Install Handy and its dependencies
dnf5 -y install gtk-layer-shell

# Dynamically fetch the .rpm matching the build architecture (ignoring .sig files)
# ARCH=$(uname -m)
# DOWNLOAD_URL=$(curl -s https://api.github.com/repos/cjpais/handy/releases/latest | grep -E "browser_download_url.*${ARCH}\.rpm\"" | cut -d '"' -f 4)

# curl -Lo /tmp/handy.rpm "$DOWNLOAD_URL"
# dnf5 -y install /tmp/handy.rpm
# rm -f /tmp/handy.rpm

# Resolve latest tag via redirect (avoids unauthenticated GitHub API rate limits in CI)
OPENLOGI_TAG=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/AprilNEA/OpenLogi/releases/latest | sed 's#.*/##')

curl -fLo /tmp/openlogi.rpm "https://github.com/AprilNEA/OpenLogi/releases/download/${OPENLOGI_TAG}/openlogi-${OPENLOGI_TAG}-linux-amd64.rpm"
dnf5 -y --setopt=tsflags=noscripts install /tmp/openlogi.rpm
rm -f /tmp/openlogi.rpm

### Remove unused Bazzite packages
# Keep: scx-*, bpftune, btrfs tools and printing.
REMOVE=(
    # gamescope, input remapping, handheld/Framework tools, Waydroid
    terra-gamescope terra-gamescope-libs ScopeBuddy
    input-remapper
    fw-fanctrl fw-ectool framework-system
    jupiter-sd-mounting-btrfs ryzenadj
    waydroid waydroid-selinux

    # Steam Deck wallpapers and Nautilus "Add to Steam"
    steamdeck-gnome-presets steamdeck-backgrounds

    # Firmware for hardware this machine doesn't have (AMD GPU, Realtek network)
    nvidia-gpu-firmware qcom-wwan-firmware mt7xxx-firmware atheros-firmware
    brcmfmac-firmware libertas-firmware tiwilink-firmware nxpwireless-firmware
    cirrus-audio-firmware

    # Intel GPU/compute, CPU daemons and firmware
    intel-opencl libva-intel-media-driver intel-gmmlib intel-igc intel-igc-libs
    thermald intel-lpmd mcelog
    intel-audio-firmware intel-gpu-firmware intel-npu-firmware intel-vsc-firmware
    iwlbluetooth-firmware iwlwifi-mld-firmware iwlwifi-mvm-firmware
    iwlwifi-dvm-firmware iwlegacy-firmware

    # Static CJK fonts; the variable version stays
    google-noto-sans-cjk-fonts

    # VM guest tools
    open-vm-tools open-vm-tools-desktop virtualbox-guest-additions
    qemu-guest-agent spice-vdagent
    hyperv-daemons hyperv-daemons-license hypervfcopyd hypervkvpd hypervvssd
)
# Skip packages Bazzite has already dropped. Use rpm rather than dnf so the build
# fails, instead of silently removing dependents, if something starts needing one.
mapfile -t INSTALLED < <(rpm -qa --qf '%{NAME}.%{ARCH}\n' "${REMOVE[@]}")
if ((${#INSTALLED[@]})); then
    rpm --erase "${INSTALLED[@]}"
fi
