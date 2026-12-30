#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Install packages

# Packages can be installed from any enabled yum repo on the image.
# RPMfusion repos are available by default in ublue main images
# List of rpmfusion packages can be found here:
# https://mirrors.rpmfusion.org/mirrorlist?path=free/fedora/updates/43/x86_64/repoview/index.html&protocol=https&redirect=1

# Install everything in one dnf transaction (one metadata load, one resolve)
dnf5 install -y \
    @cosmic-desktop \
    cosmic-monitor \
    desktop-backgrounds-compat \
    gnome-keyring

# COSMIC's dark/light defaults point to wallpapers Fedora doesn't ship.
# Use pictures that exist instead.
for mode in Dark Light; do
    f="/usr/share/cosmic/com.system76.CosmicBackground.${mode}/v1/all"
    case "${mode}" in
        Dark)  img=/usr/share/backgrounds/cosmic/COSMIC-Pattern-Dark.png ;;
        Light) img=/usr/share/backgrounds/cosmic/COSMIC-Pattern-Light.png ;;
    esac
    [ -f "${f}" ] && sed -i "s|Path(\"[^\"]*\")|Path(\"${img}\")|" "${f}"
done

# Firefox isn't in the image, so don't pin it to the dock
favorites=/usr/share/cosmic/com.system76.CosmicAppList/v1/favorites
[ -f "${favorites}" ] && sed -i '/"[^"]*firefox[^"]*",\?/Id' "${favorites}"

# Remove in one transaction as well:
# firefox, and really nobody needs htop/nvtop
dnf5 remove -y \
    firefox \
    firefox-langpacks \
    htop \
    nvtop

# add flathub remote
flatpak remote-add --if-not-exists --system flathub https://dl.flathub.org/repo/flathub.flatpakrepo

# add cosmic flatpak remote
flatpak remote-add --if-not-exists --system cosmic https://apt.pop-os.org/cosmic/cosmic.flatpakrepo

# Use a COPR Example:
#
# dnf5 -y copr enable ublue-os/staging
# dnf5 -y install package
# Disable COPRs so they don't end up enabled on the final image:
# dnf5 -y copr disable ublue-os/staging

#### Example for enabling a System Unit File

# Only accept corvi updates that are signed with our cosign key
# (key: /etc/pki/containers/corvi.pub, from system_files)
command -v jq >/dev/null || dnf5 install -y jq
POLICY=/etc/containers/policy.json
jq --arg key /etc/pki/containers/corvi.pub \
    '.transports.docker["ghcr.io/stiat/corvi"] = [{"type": "sigstoreSigned", "keyPath": $key, "signedIdentity": {"type": "matchRepository"}}]' \
    "${POLICY}" > /tmp/policy.json
mv /tmp/policy.json "${POLICY}"

systemctl enable podman.socket

# Keep the login screen keyboard layout in sync with the system layout
systemctl enable corvi-greeter-xkb.service
systemctl enable cosmic-greeter
