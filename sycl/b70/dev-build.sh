#!/bin/bash
# Native (no-Docker) dev build of the SYCL engine for Arc Pro B70 (Battlemage, bmg-g31), with the kernel parity tests.
#   sycl/b70/dev-build.sh [BUILD_DIR] [extra cmake -D... args]
# Uses versioned oneAPI components (no setvars.sh, no `latest` symlinks) so several toolchains can live side by side.
# Override with ONEAPI_ROOT, ONEAPI_COMPILER, ONEAPI_MKL, ONEAPI_TBB, ONEAPI_UMF, ONEAPI_TCM, JOBS.
set -euo pipefail
here=$(cd "$(dirname "$0")/../.." && pwd)
build=${1:-build-dev}; shift || true
extra=("$@")   # vars.sh parses "$@" when sourced, so save the cmake args first
root=${ONEAPI_ROOT:-/opt/intel/oneapi}
comps=("umf/${ONEAPI_UMF:-1.2}" "tcm/${ONEAPI_TCM:-1.6}" "tbb/${ONEAPI_TBB:-2023.2}"
       "compiler/${ONEAPI_COMPILER:-2026.2}" "mkl/${ONEAPI_MKL:-2026.2}")
# umf/tcm first: the compiler's vars.sh expects them to be set up already.
for c in "${comps[@]}"; do
  f="$root/$c/env/vars.sh"
  [ -f "$f" ] || { echo "dev-build: missing $f" >&2; exit 1; }
  set +u; set --; source "$f" >/dev/null 2>&1; set -u
done
icpx --version | head -1
cd "$here"
cmake -S sycl -B "$build" -G Ninja -DCMAKE_C_COMPILER=icx -DCMAKE_CXX_COMPILER=icpx \
  -DSTRATA_SYCL_AOT=bmg-g31 -DSTRATA_SYCL_PARITY=ON -DCMAKE_BUILD_TYPE=Release "${extra[@]}"
nice -n 10 cmake --build "$build" -j "${JOBS:-$(nproc)}"
echo "dev-build: done ($build)"
