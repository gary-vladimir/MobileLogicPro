#!/bin/sh
# Installs the app on the phone over Wi-Fi and opens it. Runs inside the mlp-android container.
# Use: install.sh <IP address and port of the Wireless debugging screen>
set -e
cd "$(dirname "$0")"
adb connect "$1"
adb -s "$1" install -r app/build/outputs/apk/debug/app-debug.apk
adb -s "$1" shell am start -n com.garynunez.mobilelogicpro/.MainActivity
