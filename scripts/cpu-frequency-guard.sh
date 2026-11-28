#!/bin/bash

set -euo pipefail

CPU=0
EXPECTED_CORE=8
EXPECTED_PACKAGE=0
TARGET_KHZ=4000000

CPU_PATH="/sys/devices/system/cpu/cpu${CPU}"
POLICY="/sys/devices/system/cpu/cpufreq/policy${CPU}"
MAX_FILE="${POLICY}/scaling_max_freq"

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

[[ -r "$CPU_PATH/topology/core_id" ]] ||
    fail "CPU topology unavailable"

[[ -r "$CPU_PATH/topology/physical_package_id" ]] ||
    fail "CPU package identity unavailable"

[[ "$(<"$CPU_PATH/topology/core_id")" == "$EXPECTED_CORE" ]] ||
    fail "Physical core identity changed"

[[ "$(<"$CPU_PATH/topology/physical_package_id")" == "$EXPECTED_PACKAGE" ]] ||
    fail "Physical package identity changed"

[[ -r "$POLICY/related_cpus" ]] ||
    fail "Frequency policy unavailable"

[[ "$(<"$POLICY/related_cpus")" == "$CPU" ]] ||
    fail "Frequency policy is shared or changed"

[[ "$(<"$POLICY/scaling_driver")" == "intel_pstate" ]] ||
    fail "Unexpected CPU frequency driver"

[[ -r "$MAX_FILE" && -w "$MAX_FILE" ]] ||
    fail "Frequency ceiling unavailable or not writable"

CURRENT_KHZ=$(<"$MAX_FILE")

[[ "$CURRENT_KHZ" =~ ^[0-9]+$ ]] ||
    fail "Invalid frequency value"

if (( CURRENT_KHZ != TARGET_KHZ )); then

    echo "WARN: CPU $CPU ceiling changed: ${CURRENT_KHZ} kHz"

    printf '%s\n' "$TARGET_KHZ" > "$MAX_FILE"

    ACTUAL_KHZ=$(<"$MAX_FILE")

    [[ "$ACTUAL_KHZ" == "$TARGET_KHZ" ]] ||
        fail "Frequency ceiling verification failed"

    echo "PASS: CPU $CPU restored to ${ACTUAL_KHZ} kHz"

fi
