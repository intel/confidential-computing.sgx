#!/usr/bin/env bash
#
# Copyright(c) 2026 Intel Corporation
# SPDX-License-Identifier: BSD-3-Clause
#

set -u

if (( $# == 0 )); then
    echo "usage: $0 <compiler> [compiler arguments ...]" >&2
    exit 2
fi

compiler=("$@")
tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/sgx-lvi-toolchain.XXXXXX") || exit 1
trap 'rm -rf "$tmp_dir"' EXIT

source_file="$tmp_dir/conftest.c"
object_file="$tmp_dir/conftest.o"
error_log="$tmp_dir/conftest.err"
printf '%s\n' 'int sgx_lvi_toolchain_probe(void) { return 0; }' > "$source_file"

load_flags=(
    -Wa,-mlfence-after-load=yes
    -Wa,-mlfence-before-indirect-branch=memory
    -Wa,-mlfence-before-ret=shl
)
cf_flags=(
    -Wa,-mlfence-before-indirect-branch=all
    -Wa,-mlfence-before-ret=shl
)

printf 'checking whether the assembler used by %s supports SGX LVI mitigation options... ' "${compiler[*]}"
if "${compiler[@]}" -c "$source_file" -o "$object_file" "${load_flags[@]}" 2>"$error_log" &&
   "${compiler[@]}" -c "$source_file" -o "$object_file" "${cf_flags[@]}" 2>>"$error_log"; then
    echo "yes"
    exit 0
fi

echo "no"
assembler=$("${compiler[@]}" -print-prog-name=as 2>/dev/null || true)
if [[ -n "$assembler" ]]; then
    assembler_version=$("$assembler" --version 2>/dev/null | head -n1 || true)
fi

echo "configure: error: the assembler used by '${compiler[*]}' does not support the options" >&2
echo "configure: error: required by the CVE-2020-0551 LOAD and CF mitigation builds:" >&2
echo "configure: error:   -mlfence-after-load, -mlfence-before-indirect-branch, -mlfence-before-ret" >&2
if [[ -n "${assembler:-}" ]]; then
    echo "configure: error: detected assembler: $assembler${assembler_version:+ ($assembler_version)}" >&2
fi
echo "configure: error: install a compatible system GNU assembler; patched prebuilt binutils" >&2
echo "configure: error: are no longer downloaded by make preparation." >&2
if [[ -s "$error_log" ]]; then
    echo "configure: error: compiler diagnostics follow:" >&2
    sed 's/^/  /' "$error_log" >&2
fi
exit 1
