#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build
rm -f libcarplay_mfi_file.so build/qnx-build.log
{
  echo 'TOOLCHAIN: qnx65-armv7-toolchain:8.5 (linux/amd64)'
  echo 'COMMAND: docker run --rm --platform=linux/amd64 -v "$PWD":/src qnx65-armv7-toolchain:8.5 sh build-qnx-inner.sh'
  docker run --rm --platform=linux/amd64 -v "$PWD":/src qnx65-armv7-toolchain:8.5 sh build-qnx-inner.sh
} > build/qnx-build.log 2>&1
cat build/qnx-build.log
