#!/bin/bash

set -ouex pipefail

### Install packages
# RPMfusion repos are available by default in ublue main images
# List of rpmfusion packages can be found here:
# https://mirrors.rpmfusion.org/mirrorlist?path=free/fedora/updates/39/x86_64/repoview/index.html&protocol=https&redirect=1

dnf5 install -y --refresh --enablerepo=terra vicinae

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
