#!/bin/bash
G=~/build/h713/gralloc; RK=$G/rk-lineage; AM=$G/aml
for t in $RK $AM; do echo "== $(basename $t): mapper common files"; find $t/src -path '*mapper*' -type f | sed "s#$t/##" | sort | tr '\n' ' '; echo; done
echo "== where import_buffer / free_buffer / validate are defined in aml"; grep -rnE '^\S.*\b(import_buffer|free_buffer|validate_buffer|lock\(|unlock\()\s*\(' $AM/src --include=*.cpp | grep -v stablec | head
echo "== rk equivalents (4.x mapper common)"; grep -rnE '^\S.*\b(importBuffer|freeBuffer|mali_gralloc_reference_retain|mali_gralloc_reference_release|validateBufferSize|lock|unlock)\s*\(' $RK/src/4.x $RK/src/core --include=*.cpp | head
echo "== allocator: rk vs aml src/aidl/allocator.cpp"; diff $RK/src/aidl/allocator.cpp $AM/src/aidl/allocator.cpp | grep -c '^[<>]'; grep -nE 'allocate2|isSupported|getIMapperLibrarySuffix' $AM/src/aidl/allocator.* | head
echo "== Amlogic-only bits inside the stablec mapper"; grep -nE 'Aml|aml_|AML|am_extend' $AM/src/stablec/mapper/*.cpp $AM/src/stablec/mapper/*.hpp | head -20
