#!/usr/bin/env bash
# Runs once inside the Containerfile build. Everything here must be non-interactive.
# This image is the general desktop only; personal tools belong on top of it
# (rpm-ostree layering, Flatpak, distrobox, or a derived image).
set -xeuo pipefail

V="${FEDORA_VERSION:?}"
IMAGE_REF="${IMAGE_REF:?}"
B=/tmp/build

### Repositories needed at build time only (removed again at the end)
copr() {
    local owner=${1%/*} name=${1#*/}
    curl -fsSL --retry 3 -o "/etc/yum.repos.d/_build_copr_${owner}-${name}.repo" \
        "https://copr.fedorainfracloud.org/coprs/${1}/repo/fedora-${V}/${owner}-${name}-fedora-${V}.repo"
}
copr duxlabs/dms
copr duxlabs/dux-repo

### Packages
mapfile -t PKGS < <(sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$B/packages.txt")
# Weak deps off: niri's Recommends would pull waybar, fuzzel, alacritty, swaylock and
# gnome-keyring, which Dux Shell and oo7 replace. Anything needed is listed explicitly.
dnf5 -y install --setopt=install_weak_deps=False "${PKGS[@]}"

### Our files (after the install, so RPM %config files don't end up as .rpmnew)
cp -a "$B/system_files/." /

### Login: Dux Greeter on greetd
# Fedora's /usr/lib/pam.d/greetd already unlocks the oo7 keyring (pam_oo7.so auto_start).
grep -q 'pam_oo7.so auto_start' /usr/lib/pam.d/greetd

### Services
systemctl enable greetd.service          # also claims display-manager.service
systemctl enable greeter-shadow.service
systemctl enable tuned.service tuned-ppd.service
systemctl enable rpm-ostreed-automatic.timer              # stage updates; reboot to apply
systemctl enable niri-atomic-flatpak-preinstall.service   # Flathub + Bazaar (usr/share/flatpak/preinstall.d)
systemctl enable niri-atomic-flatpak-update.timer          # daily system Flatpak updates (on AC power)
systemctl --global enable gcr-ssh-agent.socket
# oo7 has no D-Bus activation file; Silverblue enables it through GNOME's presets, base-atomic doesn't.
# It must already run at login so pam_oo7 can hand it the password and unlock the keyring.
systemctl --global enable oo7-daemon.service

### Updates are downloaded and staged, never applied without a reboot
sed -i 's|^#\?AutomaticUpdatePolicy=.*|AutomaticUpdatePolicy=stage|' /etc/rpm-ostreed.conf
grep -qx 'AutomaticUpdatePolicy=stage' /etc/rpm-ostreed.conf

### Only accept updates of this image when signed by its key
# /usr/share/containers/policy.json is the default; an /etc/containers/policy.json would override it.
IMAGE_REF="$IMAGE_REF" python3 - <<'EOF'
import json, os
p = "/usr/share/containers/policy.json"
pol = json.load(open(p))
# rpm-ostree's ostree-image-signed: refuses a policy whose *default* is insecureAcceptAnything.
# Same layout as Universal Blue: default reject, then accept anything per transport ("" scope),
# so podman/distrobox behave as before and only the scopes listed below are enforced.
pol["default"] = [{"type": "reject"}]
anything = [{"type": "insecureAcceptAnything"}]
for t in ("docker", "docker-daemon", "atomic", "containers-storage", "dir",
          "oci", "oci-archive", "docker-archive", "tarball"):
    pol.setdefault("transports", {}).setdefault(t, {}).setdefault("", anything)
pol["transports"]["docker"][os.environ["IMAGE_REF"]] = [{
    "type": "sigstoreSigned",
    "keyPath": "/usr/share/pki/containers/niri-atomic.pub",
    "signedIdentity": {"type": "matchRepository"},
}]
json.dump(pol, open(p, "w"), indent=4)
EOF
mkdir -p /usr/share/containers/registries.d
printf 'docker:\n  %s:\n    use-sigstore-attachments: true\n' "$IMAGE_REF" \
    > /usr/share/containers/registries.d/niri-atomic.yaml

### Clean up
rm -f /etc/yum.repos.d/_build_copr_*.repo
dnf5 clean all
rm -rf /var/log/dnf5.log* /var/lib/dnf /run/dnf /run/selinux-policy

### Sanity checks: fail the build rather than ship a broken image
for b in niri dms dms-greeter tuigreet qs greetd fcitx5 foot nautilus; do command -v "$b"; done
test -f /usr/lib/systemd/user/dms.service
test -L /usr/lib/systemd/user/niri.service.wants/dms.service
test -L /etc/systemd/user/default.target.wants/oo7-daemon.service
test -f /usr/share/pki/containers/niri-atomic.pub
test -L /etc/systemd/system/multi-user.target.wants/niri-atomic-flatpak-preinstall.service
test -f /usr/lib/systemd/system/greetd.service.d/30-config-perms.conf
test -L /etc/systemd/system/timers.target.wants/niri-atomic-flatpak-update.timer
dbus-run-session -- true                 # used by niri-atomic-flatpak-update.service
# dbus-daemon is installed only for dbus-run-session; dbus-broker must stay the bus.
test "$(readlink /etc/systemd/system/dbus.service)" = /usr/lib/systemd/system/dbus-broker.service
test "$(readlink /etc/systemd/user/dbus.service)" = /usr/lib/systemd/user/dbus-broker.service
grep -qF "$IMAGE_REF" /usr/share/containers/policy.json
python3 -c "import json; assert json.load(open('/usr/share/containers/policy.json'))['default'][0]['type'] == 'reject'"
test "$(readlink /etc/systemd/system/display-manager.service)" = /usr/lib/systemd/system/greetd.service
! rpm -q gdm gnome-shell gnome-keyring waybar
