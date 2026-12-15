# mito_twrp_34 — TWRP 3.4 device tree for Mito T10 (MT6582)

> ## ⚠️ UNTESTED — NEVER BUILT, NEVER BOOTED
>
> This tree has not produced a recovery image yet. The TWRP that currently
> works on this device is a **prebuilt 3.1.1 binary**. Read
> [Risks](#risks) before you spend an evening building it.

## The problem this solves

The working TWRP 3.1.1 on this tablet cannot flash any ROM packaged as
`system.new.dat.br`. Its `update-binary` contains **zero** brotli symbols,
so `block_image_update()` dies with `E1001`, which TWRP surfaces as
**ERROR 7**.

I verified the fix exists on TWRP's `android-9.0` branch by reading the
source, not by assuming:

```
updater/blockimg.cpp:49     #include <brotli/decode.h>

updater/blockimg.cpp:356    bool brotli_compressed;
updater/blockimg.cpp:359    BrotliDecoderState* brotli_decoder_state;

updater/blockimg.cpp:406    static bool receive_brotli_new_data(...)
updater/blockimg.cpp:436    BrotliDecoderDecompressStream(...)

updater/blockimg.cpp:1608   params.nti.brotli_compressed =
                              android::base::EndsWith(new_data_fn->data, ".br");
updater/blockimg.cpp:1611   BrotliDecoderCreateInstance(nullptr, nullptr, nullptr);

updater/Android.mk:55       libbrotli   (in LOCAL_STATIC_LIBRARIES)
```

18 brotli references in `blockimg.cpp` on that branch. So a recovery built
from it **will** accept `.dat.br` payloads.

Note the dependency: `libbrotli` must exist in your source tree. It is
**not** in the LineageOS/AOSP Pie manifest. See [Building](#building).

## Verified values

Everything below was checked against the device or its firmware. Nothing is
invented.

| Item | Value | Source |
|---|---|---|
| `boot` / `recovery` size | 6 MiB each | `MT6582_Android_scatter.txt`, `/proc/dumchar_info` |
| kernel load address | `0x10008000` | stock `boot.img` header |
| ramdisk load address | `0x11000000` | stock `boot.img` header |
| tags address | `0x10000100` | stock `boot.img` header |
| MTK header magic | `88 16 88 58` | stock `boot.img` |
| `mmcblk0pN` map | p5=system p6=cache p7=data p8=fat | live device mount test |
| misc partition | exists, `0x2f80000`, 512 KiB | stock scatter |

## Two traps this tree deliberately avoids

Both come from copying a peer device's config blind. Both would break boot.

### 1. Load addresses

The LG Magna (MT6582, also LineageOS 16) TWRP tree uses:

```
BOARD_KERNEL_BASE := 0x80000000
--ramdisk_offset    0x04000000
```

Mito T10's LK loads at:

```
BOARD_KERNEL_BASE := 0x10000000
--ramdisk_offset    0x01000000
```

Different bootloader, same SoC. Using LG's numbers produces a kernel the
bootloader will not jump to — which is precisely what happened when an
earlier attempt spliced a donor ramdisk onto this device's kernel and got a
black screen.

### 2. Miscellaneous partition

LG sets `BOARD_HAS_NO_MISC_PARTITION := true`. Mito T10 **has** a misc
partition at `0x2f80000`. This tree sets it to `false`.

## Risks

Be honest with yourself about these before building.

1. **TWRP 3.4 on kernel 3.10 is unusual.** TWRP 3.4 normally runs on Android
   9 kernels (3.18 / 4.4+). This device has a 3.4.67 stock kernel. Recovery
   uses a different libc/bionic than the system, but expect build friction
   around `libc++`, `libbase` and `android::base` helpers.

2. **The 6 MiB budget is brutal.** See [Size](#size). Crypto is already
   disabled to buy room.

3. **`prebuilt/kernel` is not included.** You must supply an XZ-compressed
   `zImage`. The stock 3.4.67 works — no need for 3.10.108 here, and using
   the stock kernel removes one variable from a first bring-up.

4. **Sysfs paths are inherited, not re-verified.** `TW_BRIGHTNESS_PATH`,
   `TW_CUSTOM_CPU_TEMP_PATH` and the LUN path come from the 3.1.1 build.
   If brightness or battery temperature reads fail, look there first.

5. **`TW_THEME := landscape_mdpi`** for a 1280x800 panel is a guess carried
   over from the working build. `portrait_hdpi` may look better.

## Size

| Component | Approx |
|---|---|
| XZ `zImage` (stock 3.4.67) | ~3.4 MiB |
| ramdisk (gzip) | ~2.5 MiB |
| MTK headers | 1 KiB |
| **total** | **~5.9 MiB of 6.0 MiB** |

`TW_INCLUDE_CRYPTO` is `false` for exactly this reason. If the image still
overflows, drop `libbrotli`'s `enc/` objects first — only `dec/` is needed to
flash `.dat.br` files (see the notes below).

## Building

### 0. Sync with the local manifest

`local_manifests/mito_twrp.xml` sets up everything below so you do not have
to do it by hand. Copy it into your tree and sync:

```bash
mkdir -p .repo/local_manifests
cp local_manifests/mito_twrp.xml .repo/local_manifests/
repo sync -j8
```

What it does, and why each part is needed:

| Action | Reason |
|---|---|
| `<remove-project>` LineageOS recovery, add `TeamWin/android_bootable_recovery` @ `android-9.0` | LineageOS's `lineage-16.0` recovery is stock AOSP — its top-level dirs are `applypatch/`, `minui/`, `updater/` with **no** `gui/` and no `twrpTarMain/`. Building it gives plain recovery, without brotli. TeamWin's fork has `gui/`, `twrpTarMain/` and the brotli-capable `updater/blockimg.cpp`. |
| `<remove-project>` LineageOS busybox, add `TeamWin/android_external_busybox` @ `android-9.0` | TWRP's shell and applets are matched to its ramdisk. |
| Add `external/brotli` from `memediatek-oreo/android_external_brotli` @ `alps-mp-o1.mp1-V1.59` | Provides the `libbrotli` module. |
| Add the four Mito trees | device (LOS 16 and TWRP), vendor, kernel. |

Both `<remove-project>` entries are required: two projects cannot share one
path, so the LineageOS copies must go first.

### 1. Brotli is the point

The LineageOS Pie manifest does **not** include brotli:

```
aosp-mirror/platform_external_brotli   404
LineageOS/android_external_brotli      404
CyanogenMod/android_external_brotli    404
```

`updater/Android.mk` on `android-9.0` links `libbrotli`, and
`updater/blockimg.cpp` does `#include <brotli/decode.h>`. Without the module
the build stops with `module libbrotli not found`.

The repo in the manifest defines it correctly — verified from its
`Android.bp`:

```python
cc_library {
    name: "libbrotli",
    export_include_dirs: ["include/"],
    srcs: ["common/*.c", "dec/*.c", "enc/*.c"],
}
```

Any AOSP-compatible brotli tree works, as long as the module is named
`libbrotli` and exports `include/`. To add it by hand instead:

```bash
git clone https://github.com/memediatek-oreo/android_external_brotli \
    -b alps-mp-o1.mp1-V1.59 external/brotli
```

### 2. Place the kernel

```bash
mkdir -p device/mito/MITOT10_twrp/prebuilt
# XZ-compressed zImage; the stock 3.4.67 is the safest choice for a first try
cp /path/to/zImage device/mito/MITOT10_twrp/prebuilt/kernel

# verify it is actually compressed
file device/mito/MITOT10_twrp/prebuilt/kernel
```

### 3. Build

```bash
. build/envsetup.sh
lunch twrp_MITOT10-eng
mka recoveryimage
```

The image lands in `out/target/product/MITOT10_twrp/recovery.img`.

### 4. Check the size before flashing

```bash
ls -l out/target/product/MITOT10_twrp/recovery.img
# must be <= 6291456 bytes
```

If it is larger, the build will not tell you — it produces the file anyway.
Do not flash an oversized image.

## Testing without risking the device

You already have a recovery backup path: `dd` the recovery partition first.

```bash
# from a working TWRP shell
dd if=/dev/block/mmcblk0 of=/external_sd/recovery-backup.img \
   bs=4096 skip=9088 count=1536
```

`0x2380000 / 4096 = 9088` and `0x600000 / 4096 = 1536`.

Then flash the new image and, if it does not boot, restore with the same
`dd` in reverse.

## Layout

```
mito_twrp_34/
├── AndroidProducts.mk
├── BoardConfig.mk
├── twrp_MITOT10.mk
├── mkbootimg.mk              MTK 512-byte header wrapper (vendored)
├── recovery/root/etc/twrp.fstab
├── vendor_manifest/manifest.xml
├── local_manifests/mito_twrp.xml   repo sync setup
└── prebuilt/kernel          (gitignored — you supply it)
```

This tree is self-contained: `mkbootimg.mk` is vendored rather than borrowed
from the LOS 16 device tree, so you can build recovery without syncing it.

## Credits

Structure and TWRP flags follow `xcore995/android_device_lg_my90ds` branch
`twrp-9.0` (LG Magna, MT6582), with load addresses, partition sizes, the
misc flag and path values all replaced with this device's verified values.
Brotli behaviour confirmed by reading
`TeamWin/android_bootable_recovery` at `android-9.0`.
