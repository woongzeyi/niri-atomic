# niri-atomic

A Fedora Atomic image with **niri** + **Dux Shell** + **Dux Greeter**, built daily on Fedora's
desktop-less `quay.io/fedora-ostree-desktops/base-atomic` image.

It aims to be a complete, fairly neutral desktop, without personal tools baked in. Add your
own on top with Flatpak, distrobox, `rpm-ostree install`, or an image of your own that starts
`FROM` this one. Inspired by [Zirconium](https://github.com/zirconium-dev/zirconium), but kept
smaller: one plain Containerfile, and Fedora packages wherever possible.

## What's in it
- **Session:** niri, xwayland-satellite, xdg-desktop-portal-gnome/gtk.
- **Shell:** Dux Shell (`dms`) with quickshell, dux-gop, dux-search and matugen, from the `duxlabs`
  COPRs. It starts with niri through `niri.service.wants/dms.service`. Dux provides the bar,
  notifications, launcher, polkit agent, clipboard history, lock screen and night light.
- **Login:** greetd with Dux Greeter on its own niri instance. tuigreet is installed as a text
  fallback (see `/etc/greetd/config.toml`).
- **Keyring:** oo7, unlocked at login. gcr-ssh-agent is the SSH agent.
- **Input:** the fcitx5 framework starts with niri. Add an engine yourself (`fcitx5-rime`,
  `fcitx5-mozc`, `fcitx5-hangul`, …).
- **Apps:** foot (terminal), Nautilus with gvfs. On first boot (with network), Flathub is added and
  **Bazaar** (app store for Flatpaks) is installed through `flatpak preinstall`. If you uninstall it, it
  stays uninstalled. The list is in `/usr/share/flatpak/preinstall.d/`.
- **Power:** tuned + tuned-ppd.
- **Updates:** `rpm-ostreed-automatic.timer` stages updates, and they apply on the next reboot.
  System Flatpaks update daily on AC power (`niri-atomic-flatpak-update.timer`).
  Images are signed, and the image only accepts signed updates of itself.

The full package list is in [`build_files/packages.txt`](build_files/packages.txt).

## Switching to it (from any Fedora Atomic / bootc system)
```bash
sudo ostree admin pin 0                                  # optional: keep the current OS in the boot menu
sudo bootc switch ghcr.io/woongzeyi/niri-atomic:latest   # first switch: unverified
systemctl reboot
sudo bootc switch --enforce-container-sigpolicy ghcr.io/woongzeyi/niri-atomic:latest
```
After the first login: `dms setup` (a starter niri config with Dux keybinds) and
`dms-greeter sync` (to share your Dux theme with the login screen).

## Tags
`latest`, `45`, and `45-YYYYMMDD` (pin one of these to hold a specific build).

## Forking
CI publishes to `ghcr.io/<owner>/niri-atomic`, and the build bakes that name into the signature
policy. Generate your own key pair (`cosign generate-key-pair`). Commit the public key as both
`cosign.pub` and `system_files/usr/share/pki/containers/niri-atomic.pub`, and store the private
key as the `SIGNING_SECRET` repository secret.
