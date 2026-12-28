#!/bin/sh
set -eux
cd /src
export PATH=/opt/qnx650/host/linux/x86/usr/bin:$PATH
export QNX_HOST=/opt/qnx650/host/linux/x86
export QNX_TARGET=/opt/qnx650/target/qnx6
CC=arm-unknown-nto-qnx6.5.0eabi-gcc
"$CC" --version | head -1
"$CC" \
  -shared -fPIC -O2 -std=gnu99 \
  -fvisibility=hidden -fdata-sections -ffunction-sections \
  -D__QNX__ -DENABLE_LOGGING=0 -mfpu=neon -mfloat-abi=softfp \
  -Isource/hook -Isource/wireless/daemon/src \
  source/hook/wireless/mfi_file.c source/wireless/daemon/src/file_mfi.c \
  -Wl,--gc-sections -Wl,-soname,libcarplay_mfi_file.so \
  -Wl,--version-script=/src/mfi_only.exports.map \
  -o /src/libcarplay_mfi_file.so
arm-unknown-nto-qnx6.5.0eabi-readelf -h -d -Ws --dyn-syms /src/libcarplay_mfi_file.so
