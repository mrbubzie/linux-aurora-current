#!/usr/bin/env bash
set -euo pipefail

cp /kit/pkg/{PKGBUILD,config} /work/
cd /work
rustup toolchain install 1.99.1 --profile minimal --component rust-src --component rustfmt
export PKGDEST=/output
cp /etc/makepkg.conf /work/makepkg.conf
printf "%s\n" "PKGEXT='.pkg.tar.zst'" >> /work/makepkg.conf
makepkg --config /work/makepkg.conf --noconfirm --log

cd /output
shopt -s nullglob
kernel=(linux-aurora-7.3.0.aurora.20261129-*-aarch64.pkg.tar.zst)
headers=(linux-aurora-headers-7.3.0.aurora.20261129-*-aarch64.pkg.tar.zst)
test "${#kernel[@]}" = 1
test "${#headers[@]}" = 1
bsdtar -tf "${kernel[0]}" > /work/kernel-files
bsdtar -tf "${headers[0]}" > /work/headers-files

kernel_image=$(grep -E '^usr/lib/modules/7\.3\.0-[0-9]+-aurora-ARCH/vmlinuz$' /work/kernel-files)
module_dir=${kernel_image%/vmlinuz}
awk -v prefix="$module_dir/dtbs/" '
  index($0, prefix) == 1 && /\.dtb$/ { print substr($0, length(prefix) + 1) }
' /work/kernel-files | LC_ALL=C sort > /work/apple-dtbs.txt
diff -u /kit/ci/apple-dtbs.txt /work/apple-dtbs.txt
install -m644 /work/apple-dtbs.txt APPLE-DTBS.txt
grep -E "^$module_dir/kernel/.*/aurora\.ko(\.(zst|xz|gz))?$" /work/kernel-files
grep -Fx "$module_dir/build/Module.symvers" /work/headers-files
grep -Fx "$module_dir/build/Makefile" /work/headers-files

sha256sum "${kernel[0]}" "${headers[0]}" APPLE-DTBS.txt > SHA256SUMS
