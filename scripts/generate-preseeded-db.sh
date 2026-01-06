#!/bin/bash
#
# Generate a pre-seeded F-Droid database for inclusion in assets.
#
# This script extracts the F-Droid database from a running device/emulator
# after it has synced, then packages it for inclusion in the APK.
#
# Prerequisites:
#   - ADB connected to a device/emulator with F-Droid installed and synced
#   - Root access or run as debuggable build
#
# Usage:
#   ./generate-preseeded-db.sh
#
# Output:
#   app/src/main/assets/fdroid_db.zip

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
ASSETS_DIR="$PROJECT_DIR/app/src/main/assets"
OUTPUT_FILE="$ASSETS_DIR/fdroid_db.zip"
TEMP_DIR=$(mktemp -d)

echo "=== F-Droid Pre-seeded Database Generator ==="
echo ""

# Check ADB connection
if ! adb get-state >/dev/null 2>&1; then
    echo "ERROR: No device connected via ADB"
    echo ""
    echo "Please connect a device or start an emulator with F-Droid installed and synced."
    exit 1
fi

echo "Step 1: Checking if F-Droid has synced..."
DB_SIZE=$(adb shell "su -c 'stat -c %s /data/data/org.fdroid.fdroid/databases/fdroid_db 2>/dev/null || echo 0'" | tr -d '\r')

if [ "$DB_SIZE" -lt 1000000 ]; then
    echo "WARNING: Database size is $DB_SIZE bytes, which seems too small."
    echo "Make sure F-Droid has completed its initial sync before running this script."
    echo ""
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

echo "Step 2: Extracting database from device..."
# Force F-Droid to checkpoint WAL to main database
adb shell "su -c 'sqlite3 /data/data/org.fdroid.fdroid/databases/fdroid_db \"PRAGMA wal_checkpoint(TRUNCATE);\"'" || true

# Pull the database
adb shell "su -c 'cat /data/data/org.fdroid.fdroid/databases/fdroid_db'" > "$TEMP_DIR/fdroid_db"

# Check if extraction succeeded
if [ ! -f "$TEMP_DIR/fdroid_db" ] || [ ! -s "$TEMP_DIR/fdroid_db" ]; then
    echo "ERROR: Failed to extract database"
    echo ""
    echo "Try running with root:"
    echo "  adb root"
    echo "  ./generate-preseeded-db.sh"
    rm -rf "$TEMP_DIR"
    exit 1
fi

echo "Step 3: Creating compressed archive..."
mkdir -p "$ASSETS_DIR"
cd "$TEMP_DIR"
zip -9 "$OUTPUT_FILE" fdroid_db

# Get file sizes
ORIGINAL_SIZE=$(stat -c %s "$TEMP_DIR/fdroid_db")
COMPRESSED_SIZE=$(stat -c %s "$OUTPUT_FILE")

echo ""
echo "=== Success! ==="
echo "Original size:   $(numfmt --to=iec $ORIGINAL_SIZE)"
echo "Compressed size: $(numfmt --to=iec $COMPRESSED_SIZE)"
echo "Output file:     $OUTPUT_FILE"
echo ""
echo "The pre-seeded database is now ready for inclusion in the APK."

# Cleanup
rm -rf "$TEMP_DIR"
