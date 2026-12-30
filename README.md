<p align="center">
  <img width="400" alt="corvi" src="https://github.com/user-attachments/assets/04a254b3-79cf-4b21-ade5-209cdf7b31a7" />
</p>

# corvi

An atomic Fedora image with the [COSMIC](https://system76.com/cosmic) desktop, built on
[Universal Blue](https://universal-blue.org/) (`ublue-os/base-main`) with
[bootc](https://bootc-dev.github.io/bootc/).

- **COSMIC desktop** with the COSMIC greeter, plus `cosmic-monitor` and `gnome-keyring`
- **Atomic:** the system is one image. Updates are applied as a whole, and you can always
  roll back to the previous version.
- **Signed:** every image is signed with cosign, and installed systems only accept signed
  updates.
- **Flatpak ready:** Flathub and the COSMIC Flatpak remote are already set up.
- **Pick your browser:** no browser is preinstalled. On your first login,
  [corvi-browser-setup](https://github.com/STiAT/corvi-browser-setup) lets you choose one or
  more browsers from Flathub and installs them for you. You can open it again any time as
  *Browser setup* in the app launcher.
- x86_64 only

## What's the purpose?
- No default browser selection / no browser lock-in
- Include codecs "ready to run" without layering - that's why corvi is based on ublue
- Keep as much to the default as possible

There are two ways to get corvi:

- [Fresh install from the ISO](#fresh-install-from-the-iso): for a new or wiped machine
- [Switch from Fedora Atomic](#switch-from-fedora-atomic): if you already run Silverblue,
  Kinoite, Fedora COSMIC Atomic, Bluefin, Aurora, Bazzite or another bootc/rpm-ostree system

## Updates & new ISO Images
- The images update automatically each friday. We think that is recent enough for the moment.
- The ISO will be published with every new release of the Cosmic Desktop
- There will be other updates, depending on the changes done to the ISO / Desktop images.

## Fresh install from the ISO

### 1. Download

Open the **[latest ISO release](../../releases/tag/latest-iso)** and download
`corvi-latest.iso` from the link in the release notes. The release always points to the most
recent build.

Download `corvi-latest.iso.sha256` from the same release, put it next to the ISO and check the
download:

```bash
sha256sum -c corvi-latest.iso.sha256
```

It should print `corvi-latest.iso: OK`.

### 2. Write it to a USB stick

The stick needs at least the size of the ISO. **Everything on it will be erased.**

- **Easiest:** [Fedora Media Writer](https://flathub.org/apps/org.fedoraproject.MediaWriter)
  (Linux, Windows, macOS). Choose *Select .iso file*, pick `corvi-latest.iso` and your stick.
- **Command line (Linux):** find your stick with `lsblk`, then replace `/dev/sdX` with it.
  Double-check the device, because `dd` overwrites it without asking.

  ```bash
  sudo dd if=corvi-latest.iso of=/dev/sdX bs=4M status=progress oflag=sync
  ```

### 3. Install

1. Boot the machine from the USB stick (usually F12, F11, F8 or Esc for the boot menu).
2. Choose **Install corvi**. If the screen stays black or garbled, restart and choose
   **Install corvi (basic graphics mode)**.
3. The installer asks for the disk, time zone, network and your user account. Make sure to
   create a user and tick **"Make this user administrator"**.
4. Reboot when it's done and remove the stick. You'll be greeted by the COSMIC login screen.

The installer installs corvi from the ISO itself, so you don't need internet during the
install. Afterwards the system gets its updates from `ghcr.io/stiat/corvi:latest`.

### Try it in a VM first

If you cloned this repo and have `just` and podman installed:

```bash
just run-vm-iso ~/Downloads/corvi-latest.iso
```

This starts a VM and opens it in your browser. GNOME Boxes or virt-manager work too: create a
new VM from the ISO with UEFI firmware, at least 4 GB RAM and 40 GB disk.

## Switch from Fedora Atomic

If you already run an atomic Fedora system, you can switch to corvi without reinstalling. Your
home folder, user account and Flatpak apps stay as they are.

Switching takes two steps. Your current system doesn't know corvi's signing key yet, so the
first switch can't check the signature. The second one turns on the signature check, using the
key that comes with corvi.

**1. Switch to corvi and reboot:**

```bash
sudo bootc switch ghcr.io/stiat/corvi:latest
systemctl reboot
```

On older systems without `bootc`, use:

```bash
sudo rpm-ostree rebase ostree-unverified-registry:ghcr.io/stiat/corvi:latest
systemctl reboot
```

**2. Turn on the signature check and reboot again:**

```bash
sudo bootc switch --enforce-container-sigpolicy ghcr.io/stiat/corvi:latest
systemctl reboot
```

Or, without `bootc`:

```bash
sudo rpm-ostree rebase ostree-image-signed:docker://ghcr.io/stiat/corvi:latest
systemctl reboot
```

**3. Check it worked:**

```bash
rpm-ostree status
```

The booted entry (marked with `●`) should show
`ostree-image-signed:docker://ghcr.io/stiat/corvi:latest`.

Notes:

- Coming from another desktop (GNOME, KDE), your old desktop settings stay in your home folder.
  They don't get in the way, but if you want a clean start you can delete them later.
- If you layered packages with `rpm-ostree install`, they are kept on top of corvi. Remove the
  ones you no longer need with `rpm-ostree uninstall` before switching, since they can block
  updates.
- **Fedora Workstation (the non-atomic one) can't be switched.** Back up your files and do a
  [fresh install from the ISO](#fresh-install-from-the-iso).

## Updates and rollback

New images are built every week. To update:

```bash
sudo bootc upgrade
systemctl reboot
```

If something is wrong after an update, go back to the previous version:

```bash
sudo bootc rollback
systemctl reboot
```

You can also pick the previous version in the boot menu.

## Verify the image yourself

The public key is in this repo at
[`system_files/etc/pki/containers/corvi.pub`](system_files/etc/pki/containers/corvi.pub):

```bash
cosign verify --key system_files/etc/pki/containers/corvi.pub ghcr.io/stiat/corvi:latest
```

## Building

- **Image:** the [Build corvi image](../../actions/workflows/build.yml) workflow builds and
  signs `ghcr.io/stiat/corvi:latest` every Friday, or when started by hand. Packages and system
  changes are in [`build_files/build.sh`](build_files/build.sh) and
  [`system_files/`](system_files/).
- **ISO:** the [Build corvi iso](../../actions/workflows/build-disk.yml) workflow builds the
  installer ISO with [image-builder](https://github.com/osbuild/image-builder) and publishes
  the latest release. The installer itself is defined in
  [`Containerfile.installer`](Containerfile.installer) and
  [`installer_files/`](installer_files/).

Based on the [ublue-os/image-template](https://github.com/ublue-os/image-template).
