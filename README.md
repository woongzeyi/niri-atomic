# niri-atomic

A personal Fedora Atomic image: **niri** + **Dux Shell** + **Dux Greeter**, built daily on
Fedora's desktop-less `quay.io/fedora-ostree-desktops/base-atomic` image. It's made for one
laptop. You can read it or fork it, but it isn't meant as a general-purpose distro.

Inspired by [Zirconium](https://github.com/zirconium-dev/zirconium), but much smaller: a
plain Containerfile, Fedora packages wherever possible, and no user dotfiles baked in.

## What's in it
- **Session:** niri (Fedora), xwayland-satellite, xdg-desktop-portal-gnome/gtk.
- **Shell:** Dux Shell (`dms`) with quickshell, dux-gop, dux-search and matugen, all from the
  `duxlabs` COPRs. It starts with niri through `niri.service.wants/dms.service`.
- **Login:** greetd with Dux Greeter on its own niri instance, plus tuigreet as a text fallback
  (see `/etc/greetd/config.toml`).
- **Keyring:** oo7, unlocked at login by Fedora's greetd PAM file. gcr-ssh-agent is the SSH agent.
- **Input:** fcitx5 + fcitx5-rime. It starts with niri, and its environment comes from `/usr/lib/environment.d`.
- **Extras:** distrobox, earlyoom (systemd-oomd masked), keyd, kitty, tailscale, tuned + tuned-ppd,
  Nautilus + gvfs.
- **Updates:** `rpm-ostreed-automatic.timer` stages updates, and they apply on the next reboot.
  Images are signed, and the image's `/usr/share/containers/policy.json` only accepts signed
  updates of this image.

All package choices are listed in [`build_files/packages.txt`](build_files/packages.txt).

## Switching to it
```bash
# 1. Keep the current deployment as a fallback (it then stays in the boot menu).
sudo ostree admin pin 0
# 2. First switch (unverified: the current OS doesn't know the key yet).
sudo bootc switch ghcr.io/woongzeyi/niri-atomic:latest
systemctl reboot
# 3. Once booted into the image, turn on signature enforcement.
sudo bootc switch --enforce-container-sigpolicy ghcr.io/woongzeyi/niri-atomic:latest
```

After the first login, set up Dux and the greeter theme as your user:
`dms setup` (or bring your own niri config with the `dms/*.kdl` includes), then
`dms-greeter sync`.

## Tags
`latest`, `45`, and `45-YYYYMMDD` (pin one of these to hold a specific build).

## Signing
`cosign.pub` (also baked in at `/usr/share/pki/containers/niri-atomic.pub`). CI signs with
the `SIGNING_SECRET` repository secret.
