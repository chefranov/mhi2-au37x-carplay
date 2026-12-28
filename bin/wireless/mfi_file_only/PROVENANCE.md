# File-backed MFi interposer: provenance and scope

This directory contains the small AirPlay-side MFi interposer used when the
installer detects that the head unit has no Apple's USB-hub authentication
chip. It is not another copy of the full wireless hook: its only purpose is to
serve the bundled public CarLink/DiPlay MFi certificate and create signatures
through the factory `libcrypto.so.2`.

## Upstream source

- Project: `luka-dev/mib2q-carplay-rgi` (GPL-3.0; its license is included here).
- Analysed hook release: `MHI2Q-2026-12-19`.
- Exact commit: `d20ac09d6f8ab54de2e049f19d95b1a24d64bc8d`.
- The following sources were copied without logic changes:
  - `hook/wireless/mfi_file.c`
    (SHA-256 `09adbe8b7a88bf8cf4767bc6a49b2c1a225c47b5a8dfb62fa829edfc82f65c03`);
  - `wireless/daemon/src/file_mfi.c`
    (SHA-256 `c22dff7aca496b0c9f93f6bcba73d8923ffad3b8367a2e4f49a194bd09824cb6`);
  - `wireless/daemon/src/file_mfi.h`
    (SHA-256 `6879a86bb1ac25b537ee81353f1acb850949fc916ac372c5083f4640811def15`).
- Required includes copied unchanged:
  `hook/framework/{logging.h,common.h,ap_status.h}`.
- The three upstream file-MFi test sources were run unchanged against this
  identity before integration. They are not duplicated in the release payload;
  only the two implementation sources and their build-required includes are
  vendored here.
- The public CarLink/DiPlay identity is in `identity/certificate.p7b` and
  `identity/identity.pk8`. It is not extracted from, or tied to, a personal
  device.

## Reproducible QNX build

- Toolchain: `luka-dev/qnx65-armv7-toolchain`, release
  `gcc15.3+gcc8.5+binutils2.47-go1.27.5-rust2026-12-15`, Docker target
  `env-8.5` on `linux/amd64`; QNX 6.5 ARM GCC 8.5.0 and binutils 2.47.
- Flags include `ENABLE_LOGGING=0`, `__QNX__`,
  `-mfpu=neon -mfloat-abi=softfp`, hidden visibility and the linker allowlist
  `mfi_only.exports.map`.
- Run `build-qnx.sh` to rebuild and `verify-qnx.sh` to inspect the resulting
  ARM object, its exact exports and its dynamic dependencies.
- The host-side cryptographic test results are recorded in `RESULTS.md`; the
  installer/runtime transition tests remain in the top-level `tests/` directory.

The interposer exports only `APSMFiPlatform_CreateSignature`,
`APSMFiPlatform_CopyCertificate` and the three SHA-1 compatibility functions
needed for the P-256 SAP digest conversion. It contains no DIO, AirPlay, HTTP,
audio, RTP, Cinemo or wireless-daemon interpositions and has no `DT_NEEDED`
entries. Factory crypto is resolved with `dlopen` at runtime.
