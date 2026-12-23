#!/usr/bin/env bash
# Collects device specifications, launch time, memory, and frame stats over ADB.
# Usage: tools/measure_android.sh [/path/to/RakitKendaraan.apk]

APK="${1:-build/RakitKendaraan.apk}"
PKG="id.rakitkendaraan.game"
ADB="${ADB:-adb}"
if ! command -v "$ADB" >/dev/null 2>&1; then
    ADB="/workspace/android-sdk/platform-tools/adb"
fi
OUT="build/android_benchmark.txt"

if ! "$ADB" get-state >/dev/null 2>&1; then
    echo "No Android device. Connect a phone with USB debugging and run again."
    exit 1
fi

{
    echo "== Device =="
    for key in ro.product.manufacturer ro.product.model ro.build.version.release \
        ro.build.version.sdk ro.product.cpu.abi ro.soc.model ro.hardware \
        ro.product.cpu.abilist; do
        echo "$key=$("$ADB" shell getprop "$key" | tr -d '\r')"
    done
    "$ADB" shell wm size
    "$ADB" shell wm density

    echo "== Install and launch =="
    "$ADB" install -r "$APK"
    "$ADB" shell am force-stop "$PKG"
    "$ADB" shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
    sleep 20

    echo "== Memory =="
    "$ADB" shell dumpsys meminfo "$PKG" | grep -E "TOTAL|Java Heap|Native Heap" | head -5

    echo "== Frame stats (gfxinfo) =="
    "$ADB" shell dumpsys gfxinfo "$PKG" | grep -E "Total frames|Janky frames|50th percentile|90th percentile|95th percentile|99th percentile" | head -10

    echo "== Start time =="
    "$ADB" shell am force-stop "$PKG"
    "$ADB" shell am start -W "$PKG"/com.godot.game.GodotApp 2>/dev/null | grep -E "TotalTime|WaitTime" || \
        echo "TotalTime unavailable; launch through the icon and read Godot's FPS overlay."
} | tee "$OUT"

echo "Report written to $OUT"
