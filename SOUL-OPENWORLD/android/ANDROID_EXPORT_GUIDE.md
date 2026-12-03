# SOUL OPENWORLD — Android APK Export & Offline Testing Guide

## 1. Install Godot 4
1. Download **Godot Engine 4.3** (or newer 4.x Standard Edition, NOT .NET needed) from https://godotengine.org/download.
2. Extract and launch Godot 4.

## 2. Open the Project
1. Click **Import** in the Godot Project Manager.
2. Browse to `SOUL-OPENWORLD/project.godot` and open it.
3. Let Godot import the local PNG textures and WAV audio files automatically.

## 3. Install Android Export Templates
1. In Godot's top menu, click **Editor -> Manage Export Templates...**.
2. Click **Download and Install** for your exact Godot 4 version.

## 4. Set Up Android Build Requirements
1. Install **OpenJDK 17** (required by Android SDK & `apksigner`).
2. Install **Android Studio** (or Android Command-Line Tools) and via SDK Manager install:
   - Android SDK Platform 34
   - Android SDK Build-Tools 34.0.0
   - Android SDK Platform-Tools (`adb`)
3. In Godot, open **Editor -> Editor Settings -> Export -> Android**:
   - Set **Java SDK Path** to your JDK 17 folder.
   - Set **Android SDK Path** to your Android SDK folder.
   - Generate a debug keystore if not present:
     ```bash
     keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android -keystore debug.keystore -storepass android -dname "CN=Android Debug,O=Android,C=US" -validity 9999 -deststoretype pkcs12
     ```
   - Point **Debug Keystore** to `debug.keystore` (user `androiddebugkey`, pass `android`).

## 5. Verify the Offline Android Export Preset
`SOUL-OPENWORLD/export_presets.cfg` is pre-configured with:
- **Export Format**: APK (`gradle_build/export_format=0`)
- **Renderer**: GL Compatibility (`gl_compatibility`) for broad 3 GB RAM Android support
- **Orientation**: Landscape
- **Architectures**: `armeabi-v7a` + `arm64-v8a`
- **Permissions**: `INTERNET = false`, `ACCESS_NETWORK_STATE = false` (100% offline)

## 6. Generate the APK
1. Open **Project -> Export...**.
2. Select the **Android** preset.
3. Click **Export Project...**, ensure **Export With Debug** is checked for test builds, and save as `soul-openworld-offline.apk`.

## 7. Install on an Android Phone
Enable **Developer Options -> USB Debugging** on your Android device, connect via USB, and run:
```bash
adb install -r build/soul-openworld-offline.apk
```
Or copy `soul-openworld-offline.apk` to your phone's Downloads folder and tap it to install.

## 8. Test in Airplane Mode
1. Turn **Airplane Mode ON** on your Android smartphone (Wi-Fi and Mobile Data OFF).
2. Launch **SOUL OPENWORLD**.
3. Verify Main Menu -> New Game, touch joystick movement, camera swipe, entering & driving vehicles, shops, jobs, in-game smartphone (all 12 apps), day/night cycle, weather, and Save/Continue persistence across app restarts.
