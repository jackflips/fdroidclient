# F-Droid Fork for Dumb OS

This is a fork of F-Droid with pre-seeded database support for instant app availability.

## What's Changed

Added `ensureDatabaseSeeded()` in `FDroidApp.onCreate()` that copies a pre-seeded
database from assets before Room initializes. This allows apps to be available
immediately on first boot without waiting for the initial repository sync.

## Building

### Prerequisites

1. **Android SDK** (compile SDK 35):
   ```bash
   # Install Android SDK command-line tools
   wget https://dl.google.com/android/repository/commandlinetools-linux-9477386_latest.zip
   unzip commandlinetools-linux-9477386_latest.zip -d ~/android-sdk/cmdline-tools
   mv ~/android-sdk/cmdline-tools/cmdline-tools ~/android-sdk/cmdline-tools/latest

   # Accept licenses and install required components
   export ANDROID_HOME=~/android-sdk
   export PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin
   sdkmanager --licenses
   sdkmanager "platforms;android-35" "build-tools;35.0.0"
   ```

2. **Java 17+** (Java 21 recommended)

### Build Steps

1. Create `local.properties`:
   ```bash
   echo "sdk.dir=$HOME/android-sdk" > local.properties
   ```

2. Build the APK:
   ```bash
   ./gradlew assembleFullRelease
   ```

3. The unsigned APK will be at:
   `app/build/outputs/apk/full/release/app-full-release-unsigned.apk`

### Signing

Sign with the ROM's platform key for system app privileges:

```bash
# Using apksigner (from Android SDK build-tools)
apksigner sign \
    --ks /path/to/platform.keystore \
    --ks-key-alias platform \
    --out F-Droid-signed.apk \
    app/build/outputs/apk/full/release/app-full-release-unsigned.apk
```

Or let the AOSP build system sign it by updating `Android.bp`:
```blueprint
android_app_import {
    name: "FDroid",
    apk: "F-Droid.apk",
    certificate: "platform",  // Use platform signing
    preprocessed: true,
}
```

## Pre-seeded Database

### Generating the Database

1. Flash the ROM with F-Droid installed
2. Connect to the device with ADB (needs root or userdebug build)
3. Open F-Droid and wait for it to sync
4. Run the generation script:
   ```bash
   ./scripts/generate-preseeded-db.sh
   ```
5. The output will be at `app/src/main/assets/fdroid_db.zip`

### How It Works

1. On first launch, `FDroidApp.onCreate()` checks if the database exists
2. If not, it extracts `fdroid_db.zip` from assets to the database location
3. Room then opens this pre-seeded database
4. Apps are immediately available - no waiting for sync
5. WorkManager still runs in the background to update the index

## Updating from Upstream

```bash
git remote add upstream https://gitlab.com/fdroid/fdroidclient.git
git fetch upstream
git merge upstream/master
```

The pre-seeding code is isolated in `ensureDatabaseSeeded()` and should rarely conflict.
