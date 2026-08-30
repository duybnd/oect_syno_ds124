# Synology DSM Rockchip Build Tools

This project is used to compile the DSM kernel for Rockchip platforms, patch the DS423 PAT/initrd, and generate
bootable `boot.img`, Rockchip `update.img`, and raw eMMC images.

## Supported Platforms

| `SOC` | Board | Kernel Config | Default DTB |
| --- | --- | --- | --- |
| `rk3399` | FriendlyElec NanoPC-T4 | `rk3399_dsm_defconfig` | `rk3399-nanopc-t4-dsm.dtb` |
| `rk3566` | WXY/OECT Box | `rk3566_dsm_defconfig` | `rk3566-oec-box-wxy4-dsm.dtb` |
| `rk3568` | RK3568 EVB1 DDR4 V10 | `rk3568_dsm_defconfig` | `rk3568-evb1-ddr4-v10.dtb` |

If `SOC` is not specified, `rk3399` is built by default. It is recommended to explicitly pass
`SOC` with every build command to avoid mixing kernels, DTBs, and initrds from different platforms.

## System Dependencies

Install on a Debian/Ubuntu host:

```bash
sudo apt-get update
sudo apt-get install -y \
build-essential bc bison flex libssl-dev libelf-dev dwarves \
cpio xz-utils patch curl e2fsprogs device-tree-compiler \
dosfstools mtools gdisk gzip vim-common \
libsodium-dev libmsgpack-dev
```

The project already includes the AArch64 cross-toolchain, `SynoXtract`, and Rockchip packaging tools,
so manual configuration of `CROSS_COMPILE` is generally not required. ## Quick Start

Run all commands from the project root directory:

```bash
cd /home/yxl/my_proj/syno
./build.sh --help
```

### RK3566 WXY/OECT

The RK3566 uses the board-specific vendor bootloader located in `tools/rkbin/rk3566/wxy-oect/`; there is no need to compile or replace U-Boot. It is recommended to execute the commands in the following order:

```bash
SOC=rk3566 JOBS="$(nproc)" ./build.sh kernel
SOC=rk3566 DSM_PAT_VERSION=7.4.1 ./build.sh pat
SOC=rk3566 ./build.sh updateimg
```

### RK3399

```bash
SOC=rk3399 JOBS="$(nproc)" ./build.sh all
```

Alternatively, you can execute the steps individually:

```bash
SOC=rk3399 ./build.sh uboot
SOC=rk3399 JOBS="$(nproc)" ./build.sh kernel
SOC=rk3399 DSM_PAT_VERSION=7.4.1 ./build.sh pat
SOC=rk3399 ./build.sh updateimg
```

### RK3568

```bash
SOC=rk3568 JOBS="$(nproc)" ./build.sh all
```

When debugging, it is recommended to execute steps individually; after modifying the kernel, simply re-run:

```bash
SOC=rk3568 JOBS="$(nproc)" ./build.sh kernel
```

## Build Targets

```text
./build.sh [all|pat|uboot|kernel|updateimg]
```

| Target | Function |
| --- | --- |
| `kernel` | Applies the current platform's defconfig; compiles `Image`, `Image.gz`, DTB, and all modules |
| `pat` | Downloads or reads the DS423 PAT, unpacks and patches the initrd, and generates `rd.bin` and `uInitrd` |
| `uboot` | Compiles U-Boot for the current platform; primarily for RK3399 and RK3568 |
| `updateimg` | Generates boot and flashing images using existing kernel, DTB, and `uInitrd` |
| `all` | Executes steps in the order: `uboot -> kernel -> pat -> updateimg` |

The kernel should be compiled using `./build.sh kernel`; do not directly call `make`
inside the kernel directory. The build script selects the appropriate defconfig, output directory, and DTB, and cleans up any obsolete module artifacts.

## Compiling the Kernel

Basic usage:

```bash
SOC=rk3566 JOBS=32 ./build.sh kernel
```

The default output directory is `build/out/kernel-7.3/`, and the main files include:

```text
build/out/kernel-7.3/arch/arm64/boot/Image
build/out/kernel-7.3/arch/arm64/boot/Image.gz
build/out/kernel-7.3/arch/arm64/boot/dts/rockchip/<DTB_NAME>
build/out/kernel-7.3/drivers/hwmon/syno_hddmon.ko
```

Overriding kernel source, output directory, configuration, or DTB:

```bash
SOC=rk3566 \
KERNEL_SRC=/path/to/linux-5.10.x \
KERNEL_BUILD=/path/to/kernel-out \
KERNEL_DEFCONFIG=rk3566_dsm_defconfig \
DTB_NAME=rk3566-oec-box-wxy4-dsm.dtb \
JOBS=32 \
./build.sh kernel
```

If a custom `KERNEL_BUILD` is used, the same value must also be passed for the subsequent `pat` and `updateimg` steps. ## Patching PAT and initrd

Download and process DS423 DSM 7.4.1-90080 by default:

```bash
SOC=rk3566 ./build.sh pat
```

Available version options:

| `DSM_PAT_VERSION` | PAT |
| --- | --- |
| `7.4.1` or `90080` | DSM 7.4.1-90080 (default) |
| `7.4` or `90075` | DSM 7.4-90075 |
| `7.3`, `7.3.2`, or `86009` | DSM 7.3.2-86009 |

Using a local PAT:

```bash
SOC=rk3566 \
DSM_PAT_VERSION=7.4.1 \
PAT_FILE=/path/to/DSM_DS423_90080.pat \
./build.sh pat
```

Using a custom download URL:

```bash
SOC=rk3566 \
PAT_URL=https://example.com/DSM_DS423_xxxxx.pat \
PAT_FILE="$PWD/build/DSM_DS423_xxxxx.pat" \
./build.sh pat
```

Main build artifacts:

```text
build/pat-extract/          PAT extraction directory
build/pat-rd/               Original initrd rootfs
build/pat-rd-patched/       Patched initrd rootfs
build/rd.bin                Patched rd.bin
build/boot-patched/uInitrd  initrd used for the packaged image
```

The `pat` stage uses `syno_hddmon.ko` from the current kernel build output; therefore,
for the first full build, you should run `kernel` before running `pat`. If `rd.bin` is already available, you can skip the PAT download and unpacking steps:

```bash
SOC=rk3566 scripts/patch-initrd-file.sh \
/path/to/rd.bin \
/path/to/rd.bin.patched
```

If you do not need to replace `syno_hddmon.ko`:

```bash
SOC=rk3566 INSTALL_SYNO_HDDMON=0 \
scripts/patch-initrd-file.sh /path/to/rd.bin
```

## Compiling U-Boot

RK3399:

```bash
SOC=rk3399 ./build.sh uboot
```

Key output files:

```text
u-boot/rk3399_loader*.bin
u-boot/uboot.img
u-boot/trust.img
```

RK3568:

```bash
SOC=rk3568 ./build.sh uboot
```

For RK3566 WXY/OECT, only the verified board-specific vendor bootloader should be used. The packaging script automatically reads:

```text
tools/rkbin/rk3566/wxy-oect/MiniLoaderAll.bin
tools/rkbin/rk3566/wxy-oect/bootloader.bin
```

Do not overwrite the board's bootloader with the generic RK3566 U-Boot unless you are prepared to perform a recovery via MaskROM. ## Generating Images

Before generating images, ensure the kernel, DTB, and `build/boot-patched/uInitrd` for the current platform are already available:

```bash
SOC=rk3566 ./build.sh updateimg
```

Standard output files:

```text
output/dsm/boot.img
output/firmware/update.img
output/dsm/<soc>-dsm-update_YYYYMMDD.img
```

For RK3566, a complete raw image containing the vendor bootloader and GPT is also generated, along with a corresponding gzip-compressed file:

```text
output/dsm/rk3566-dsm-raw_YYYYMMDD.img
output/dsm/rk3566-dsm-raw_YYYYMMDD.img.gz
```

Flashing the raw image in MaskROM/Loader mode will overwrite the target eMMC; please verify the device before proceeding:

```bash
sudo rkdeveloptool db tools/rkbin/rk3566/wxy-oect/MiniLoaderAll.bin
sudo rkdeveloptool wl 0x0 output/dsm/rk3566-dsm-raw_YYYYMMDD.img
sudo rkdeveloptool rd
```

The default size of the raw image is 128 MiB, comprising a 32 MiB `boot` partition and a `userdata` partition that occupies the remaining space. These settings can be overridden during the build process:

```bash
SOC=rk3566 \
RAW_IMAGE_SIZE=256M \
BOOT_PART_SIZE=32M \
EXTRA_PARTS='rdnew:16M,userdata:0' \
./build.sh
```

## Common Environment Variables

| Variable | Description |
| --- | --- |
| `SOC` | `rk3399`, `rk3566`, or `rk3568`; defaults to `rk3399` |
| `JOBS` | Number of parallel kernel compilation jobs; defaults to `nproc` |
| `DSM_PAT_VERSION` | PAT version selection; defaults to `7.4.1` |
| `PAT_FILE` | Local PAT file path |
| `PAT_URL` | Custom PAT download URL |
| `KERNEL_SRC` | Kernel source directory; defaults to `linux-5.10.x` |
| `KERNEL_BUILD` | Kernel output directory; defaults to `build/out/kernel-7.3` |
| `KERNEL_DEFCONFIG` | Overrides the default defconfig for the current platform |
| `DTB_NAME` | Overrides the default DTB filename for the current platform |
| `CROSS_COMPILE` | Overrides the auto-detected cross-toolchain prefix |
| `UBOOT_DEFCONFIG` | Overrides the U-Boot defconfig for the current platform |
| `SYNO_MAX_DISKS` | Number of built-in DSM drive bays in initrd; defaults to `6` |
| `SYNO_SATA_PCIE_ROOT` | `pcie_root` for RK3399/RK3568 SATA HBA |
| `SYNO_MAC1` | Fixed LAN1 MAC address (12-digit hex, no colons) |
| `SYNO_SN` | Fixed DSM serial number |
| `SYNO_CUSTOM_SN` | Fixed custom serial; defaults to the value of `SYNO_SN` |
| `SYNO_FW_VERSION` | DSM bootarg version tag; defaults to `M.115` |
| `SWIOTLB` | Kernel `swiotlb` bootarg; defaults to `32768` |
| `COHERENT_POOL` | Kernel `coherent_pool` bootarg; defaults to `4M` |
| | `DEBUG_BOOTARGS` | Temporarily append kernel debug parameters |
| `OUTPUT_DATE` | Output file date; defaults to `YYYYMMDD` |

Example of setting fixed identity information and repackaging:

```bash
SOC=rk3566 \
SYNO_MAC1=021132423001 \
SYNO_SN=RKG3566DS42301 \
SYNO_FW_VERSION=M.115 \
./build.sh updateimg
```

## Directory Structure

```text
build.sh                 Top-level build entry point
linux-5.10.x/            DSM/Rockchip kernel source code
u-boot/                  Rockchip U-Boot source code
scripts/                 Build, PAT, and image scripts
patches/                 initrd patches and overlays
tools/SynoXtract/        PAT unpacking tool
tools/linux_pack/        Rockchip update.img packaging tool
tools/rkbin/             rkbin and partition descriptions for various SoCs/boards
build/                   Intermediate artifacts and kernel output
output/                  Final boot and flashing images
```

## Important Notes

- After modifying the kernel, run `SOC=<soc> ./build.sh kernel`.
- After modifying initrd patches, run `SOC=<soc> ./build.sh pat`, followed by `updateimg`.
- When switching the `SOC`, re-run the `kernel` and `pat` steps; do not reuse the initrd from the previous platform.
- The `updateimg` command uses existing artifacts only; it does not automatically recompile the kernel or re-patch the PAT.
- RK3566 WXY/OECT models use a vendor bootloader; the `uboot` target is not required for the standard workflow.
