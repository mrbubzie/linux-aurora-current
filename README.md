# Aurora 7.3.6 for Asahi Arch Linux ARM

This build kit combines Omacom's `carry/aurora-7.3` kernel at
`c27570ea293657ea08f13ccb2ceac94fd3ade6bb` with the Linux 7.3.6 stable
update. GitHub Actions builds installable ARM64 packages from the pinned
source and the included port patch. The configuration combines the
[Asahi Alarm kernel config](https://github.com/asahi-alarm/PKGBUILDs/tree/382f65b37a307af13b41313427fca002e665862f/linux-asahi)
with Aurora's `asahi.config`. It uses 16 KiB kernel pages and includes Aurora's
experimental mixed-page-size userspace support and Rust AGX driver.
DWARF debug info and BTF are disabled to reduce runner disk usage.

## Build in GitHub Actions

1. Extract this ZIP into the root of a repository you control. Include the
   hidden `.github` directory when you commit the files.
2. Push to the repository's default branch. Open **Actions → Build Aurora
   7.3.6 for Asahi Arch → Run workflow**.
3. After a successful run, download and unzip
   **aurora-7.3.6-asahi-arch-aarch64** from the run's **Artifacts** section.

The workflow runs on GitHub's native `ubuntu-24.04-arm` runner and verifies
the signature of the Arch Linux ARM build environment. It uses LLVM,
Rust 1.99.1, and the corrected bindgen bundled with Aurora. A separate
build-log artifact is available if the packaging step fails. During dependency
downloads inside Docker, pacman skips its Landlock filesystem restrictions
to accommodate the runner. Package signature verification remains enabled.

### Build outputs

- `linux-aurora-7.3.6-3-aarch64.pkg.tar.zst` contains the kernel, modules,
  and all 138 Apple DTBs listed in the patched Aurora source.
- `APPLE-DTBS.txt` lists every DTB verified inside the kernel package.
- `linux-aurora-headers-7.3.6-3-aarch64.pkg.tar.zst` contains the matching
  build headers and tools.
- `SHA256SUMS` covers both packages and the DTB list.

## Device coverage

One kernel package contains the board files and drivers for Aurora's Apple
Silicon targets. The board list includes every Apple DTB name in
[Asahi Linux 7.3.6-1](https://github.com/AsahiLinux/linux/blob/asahi-7.3.6-1/arch/arm64/boot/dts/apple/Makefile)
plus 18 Aurora entries, including firmware-specific variants and experimental
boards. The 138 entries include variants and older Apple platforms.
See [Asahi's feature matrix](https://asahilinux.org/docs/platform/feature-support/overview/)
and the [Aurora release notes](https://github.com/omacom/linux-aurora/releases)
for model, firmware and userspace requirements. The board-list check verifies
packaging coverage. Boot and individual hardware features require on-device
verification.

The build also checks that every enabled setting in Aurora's Apple config
survives Kconfig resolution. The Arch configuration enables the EDAC core
so Aurora's Apple SoC error-reporting driver is built as a module.

## Install alongside the Asahi kernel

These steps assume an existing Asahi Alarm aarch64 installation with the
standard initramfs tooling and m1n1 1.9.9 or newer. Keep `linux-asahi` installed
and its boot entry available. If your setup uses a shared DTB bundle,
check `/etc/m1n1.conf` before installing. Some versions of Asahi's
`update-m1n1` select DTBs from the newest `*-ARCH` module directory.

From the extracted artifact directory:

```bash
sha256sum -c SHA256SUMS
sudo pacman -U ./linux-aurora-7.3.6-3-aarch64.pkg.tar.zst \
  ./linux-aurora-headers-7.3.6-3-aarch64.pkg.tar.zst
```

On standard mkinitcpio setups, the pacman hook generates the Aurora initramfs
and copies the EFI-stub kernel image to the configured boot directory. Read
the hook output and check that both Aurora and your current kernel have
boot entries before rebooting. If you use the standard Asahi Arch GRUB
setup, regenerate its menu after installation:

```bash
sudo grub-mkconfig -o /boot/grub/grub.cfg
```

Select the Aurora entry and check `uname -r` for `7.3.6-3-aurora-ARCH`.
If it fails to start, select your previous kernel from the boot menu.
Once booted into that kernel, you can remove the Aurora packages with
`sudo pacman -R linux-aurora linux-aurora-headers` and regenerate the GRUB menu.

Aurora hardware support depends on model, boot firmware and GPU userspace.
Check the [upstream release notes](https://github.com/omacom/linux-aurora/releases)
for combinations that require a matching Aurora bootloader or Mesa build.
This kit provides a kernel and headers.

## Source update

The package applies `pkg/aurora-7.3.6.patch.xz` to the pinned Omacom source.
The patch was produced by a three-way merge with the Linux `v7.3` tree
(`c03c1a14507dfaf8b856c2608f9ac216021fc222`) as the base and the stable
`v7.3.6` tree (`1a0388846138eda9f6eb4258ff227a223afc2f52`) as the other
side. Conflicts were resolved in both Apple-specific code and shared
subsystems. The patch applies cleanly to the downloaded Omacom archive,
and Kbuild reports version 7.3.6. Local ARM64 cross-checks compiled the
Apple device trees and affected C files, and linked the Aurora GPU, Apple
SEP and T8152 audio driver objects. The five Apple AOP sensor drivers also
passed a local ARM64 compile after updating the motion driver’s IRQ binding. The native package build and a hardware
boot still require verification.
