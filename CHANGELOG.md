# Changelog

## 0.1.0 (source prepared, not built)

Base: OrangeFox R12.0_1 / fox_12.1 / KextNor sagit device tree.

### Changed

- Removed `TW_SCREEN_BLANK_ON_BOOT` to fix the Mi 6 touch-controller issue after screen wake.
- Enforced `TW_NO_SCREEN_BLANK` and `TW_NO_SCREEN_TIMEOUT` at both BoardConfig and product level.
- Default language set to `zh_CN`.
- Default timezone remains `CST-8` (Asia/Shanghai, no DST).
- Custom recovery identity: `TW_DEVICE_VERSION := sagit-custom`.
- Enabled `TW_INCLUDE_REPACKTOOLS`.
- Enabled `TW_EXCLUDE_TWRPAPP`.
- Removed the unused microSD fstab entry (Mi 6 has no card slot).
- Maintainer string changed to `sagit-custom`.

### Kept

- NTFS, exFAT, FUSE, FBE/FDE decryption, ADB, MTP, fastbootd, sideload.
- Boot/Recovery/System/Vendor/Cust/Persist/Splash/EFS/Modem/aboot backup entries.
- Magisk/Fox Addons/AromaFM support from the base build.

### Not done yet

- Source has not been compiled in this environment.
- No on-device test has been performed.
