#!/usr/bin/env bash
set -euo pipefail
test "$(uname -m)" = aarch64

cat >/etc/pacman.d/mirrorlist <<'MIRRORS'
Server = https://mirror.math.princeton.edu/pub/archlinuxarm/$arch/$repo
Server = https://ca.us.mirror.archlinuxarm.org/$arch/$repo
MIRRORS

pacman-key --init
pacman-key --populate archlinuxarm
# Docker can deny Landlock rules while pacman drops to its download user.
# Skip only the filesystem sandbox on the two download transactions.
pacman --disable-sandbox-filesystem -Sy --needed --noconfirm archlinuxarm-keyring
pacman-key --populate archlinuxarm
pacman --disable-sandbox-filesystem -Syu --needed --noconfirm \
  base-devel bc bison clang cpio dtc flex git kmod libelf lld llvm openssl patch perl python rustup xz
pacman -Scc --noconfirm

install -d -o alarm -g alarm /work
chown alarm:alarm /output
runuser -u alarm -- bash /kit/ci/build-package.sh
