#!/usr/bin/env bash
set -euo pipefail

cp /kit/pkg/{PKGBUILD,config,aurora-7.3.6.patch.xz} /work/
cd /work
rustup toolchain install 1.99.1 --profile minimal --component rust-src --component rustfmt
export PKGDEST=/output
cp /etc/makepkg.conf /work/makepkg.conf
printf "%s\n" "PKGEXT='.pkg.tar.zst'" >> /work/makepkg.conf
makepkg --config /work/makepkg.conf --noconfirm --log

cd /output
shopt -s nullglob
kernel=(linux-aurora-7.3.6-*-aarch64.pkg.tar.zst)
headers=(linux-aurora-headers-7.3.6-*-aarch64.pkg.tar.zst)
test "${#kernel[@]}" = 1
test "${#headers[@]}" = 1
bsdtar -tf "${kernel[0]}" > /work/kernel-files
bsdtar -tf "${headers[0]}" > /work/headers-files

module_dir=usr/lib/modules/7.3.6-1-aurora-ARCH
grep -Fx "$module_dir/vmlinuz" /work/kernel-files
grep -Fx "$module_dir/dtbs/t8112-j413.dtb" /work/kernel-files
grep -E "^$module_dir/kernel/.*/aurora\.ko(\.(zst|xz|gz))?$" /work/kernel-files
grep -Fx "$module_dir/build/Module.symvers" /work/headers-files
grep -Fx "$module_dir/build/Makefile" /work/headers-files

sha256sum "${kernel[0]}" "${headers[0]}" > SHA256SUMS
