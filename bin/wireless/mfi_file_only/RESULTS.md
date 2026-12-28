# File-backed MFi verification results

## Binary identity

- File: `libcarplay_mfi_file.so`.
- Size: **18,664 bytes**.
- SHA-256: `e5ebe1095f61a990a5e6d5f98d2ae33399ab6b7a77e3e9914c68e0b465b9906f`.
- Format: ELF32 little-endian, ARM EABI5, soft-float ABI, shared object.
- SONAME: `libcarplay_mfi_file.so`.
- Dynamic exports: exactly the five symbols listed in `mfi_only.exports.map`.
- `DT_NEEDED`: none. In particular there is no dependency on libcrypto,
  libairplay, libbacktrace, a wireless hook or the wireless daemon.

Identity hashes:

- `identity/certificate.p7b`:
  `634a93dd6c4338080524025411752597ecb828591839cd062a8292fd7e9e844e`.
- `identity/identity.pk8`:
  `bd50eda2d8dd95a8464440f1aebca7068dcab46a2461ecaf826c7f98f5621a75`.

## Cryptographic host tests

All upstream file-MFi tests passed with ASan/UBSan:

- file-MFi shim certificate/key parsing and signing;
- active P-256 identity, including SAP and the SHA-1 to SHA-256 remap;
- active RSA identity;
- inactive operation with no environment variables;
- partial configuration with only one identity variable;
- MFi Pair-Setup M4 behaviour.

## Target test — 22 December 2026

The verified binary was loaded on an Audi A3 `MHI2_ER_AU37x_P5089` / `MU1326`
with no CarPlay USB hub/chip, after chefranov's hook in this exact order:

```
/mnt/app/eso/hmi/lib/libcarplay_hook.so:/mnt/app/eso/hmi/lib/libcarplay_mfi_file.so
```

The public identity and both `CP_MFI_CERT_FILE` / `CP_MFI_KEY_FILE` variables
were supplied to the wireless daemon and the CarPlay child. Results confirmed
on the car:

- wireless CarPlay session and 800x480 video ready;
- music and audio active;
- navigation, including the Virtual Cockpit;
- calls and microphone;
- wireless recovery and automatic reconnection the next day.

Before this interposer was added, `/pair-verify` returned 200 OK but the
encrypted channel closed with error `-6753`. The same session proceeded to
video and audio once the two missing AirPlay MFi entry points were provided.
Sanitised session logs are available for review; they contain no personal data.

Remaining accessory checks not claimed here are Siri, every audio/control
surface and long-drive stability. No results are claimed for other firmware or
for a different identity.
