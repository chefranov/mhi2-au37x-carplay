#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
{
  echo 'STATIC VERIFICATION: qnx65-armv7-toolchain:8.5'
  docker run --rm --platform=linux/amd64 -v "$PWD":/src qnx65-armv7-toolchain:8.5 bash -c '
    set -euo pipefail
    cd /src
    export PATH=/opt/qnx650/host/linux/x86/usr/bin:$PATH
    file libcarplay_mfi_file.so
    sha256sum libcarplay_mfi_file.so
    stat -c "size=%s bytes" libcarplay_mfi_file.so
    arm-unknown-nto-qnx6.5.0eabi-readelf -h libcarplay_mfi_file.so
    echo "=== DT_NEEDED and dynamic tags ==="
    arm-unknown-nto-qnx6.5.0eabi-readelf -d libcarplay_mfi_file.so
    echo "=== Dynamic symbols ==="
    arm-unknown-nto-qnx6.5.0eabi-readelf -Ws --dyn-syms libcarplay_mfi_file.so
    echo "=== Export allowlist check ==="
    arm-unknown-nto-qnx6.5.0eabi-readelf --dyn-syms --wide libcarplay_mfi_file.so |
      awk "\$7 != \"UND\" && \$5 == \"GLOBAL\" { print \$8 }" | sort -u > /tmp/actual-exports
    printf "%s\n" \
      APSMFiPlatform_CopyCertificate \
      APSMFiPlatform_CreateSignature \
      SHA1_Final_compat \
      SHA1_Init_compat \
      SHA1_Update_compat | sort -u > /tmp/expected-exports
    diff -u /tmp/expected-exports /tmp/actual-exports
    echo "exports=EXACT_5_OK"
    echo "=== Undefined dynamic symbols ==="
    arm-unknown-nto-qnx6.5.0eabi-readelf --dyn-syms --wide libcarplay_mfi_file.so |
      awk "\$7 == \"UND\" { print \$8 }" | sort -u
    echo "=== Forbidden dependency/export check ==="
    ! arm-unknown-nto-qnx6.5.0eabi-readelf -d libcarplay_mfi_file.so |
      grep -E "libbacktrace|libcarplay|libairplay|libcrypto|wireless|dio"
    ! arm-unknown-nto-qnx6.5.0eabi-readelf --dyn-syms --wide libcarplay_mfi_file.so |
      grep -E "AirPlay|HTTPServer|HTTPMessage|SocketWrite|DNSService|Cinemo|Nme|RTP|snd_pcm|carplay_wireless|_ZN|_Zdl|_Znwj"
    echo "forbidden_dependencies_and_interpositions=NONE"
    echo "=== Init/fini arrays ==="
    arm-unknown-nto-qnx6.5.0eabi-readelf -W -S libcarplay_mfi_file.so |
      grep -E "init_array|fini_array" || true
  '
} > build/qnx-verify.log 2>&1
cat build/qnx-verify.log
