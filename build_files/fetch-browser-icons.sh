#!/usr/bin/bash
# Download the Flathub icon of every browser in corvi-browser-setup's
# src/browsers.rs into <output dir>. Runs in the browser-setup stage of the
# Containerfile. A missing icon doesn't fail the build: the app then falls
# back to Flathub's catalog at runtime, or a generic icon.
set -uo pipefail

src="${1:?usage: fetch-browser-icons.sh <corvi-browser-setup source> <output dir>}"
out="${2:?usage: fetch-browser-icons.sh <corvi-browser-setup source> <output dir>}"
mkdir -p "${out}"

mapfile -t ids < <(grep -oP 'id: "\K[^"]+' "${src}/src/browsers.rs")
if [[ ${#ids[@]} -eq 0 ]]; then
    echo "No browser IDs found in ${src}/src/browsers.rs" >&2
    exit 1
fi

for id in "${ids[@]}"; do
    # Flathub's API names the icon URL; fall back to its usual location
    url=$(curl -fsSL --retry 3 "https://flathub.org/api/v2/appstream/${id}" | jq -r '.icon // empty') || url=""
    [[ -z "${url}" ]] && url="https://dl.flathub.org/media/icons/128x128/${id}.png"
    if curl -fsSL --retry 3 -o "${out}/${id}.png.tmp" "${url}"; then
        mv "${out}/${id}.png.tmp" "${out}/${id}.png"
        echo "icon for ${id}: ${url}"
    else
        rm -f "${out}/${id}.png.tmp"
        echo "WARNING: no icon for ${id} (${url})" >&2
    fi
done
