# Building the Android app

The project is set up for Android: Compatibility (OpenGL) renderer, landscape, ETC2/ASTC texture import, an `export_presets.cfg` with an "Android" preset (arm64, immersive mode, package `com.bytebandit.lighthouse`).

## One-time setup (on your computer)
1. Godot 4.3 with **export templates** installed: Editor > Manage Export Templates > Download.
2. Install the Android SDK (Android Studio's command-line tools are enough) and JDK 17.
3. Editor > Editor Settings > Export > Android: set the Android SDK path, the JDK path and a debug keystore (Godot can create one: `keytool -genkey -v -keystore debug.keystore -alias androiddebugkey -storepass android -keypass android -keyalg RSA -validity 14000`).
4. Phone: enable Developer options and USB debugging.

## Build and run
1. Open the project, then Project > Export > Android. Fix anything the red messages ask for (SDK/keystore paths).
2. Plug in the phone and press the Android icon at the top right (Remote Debug) to install and run, or choose Export Project to make `build/lighthouse.apk`.
3. First import after adding sounds/textures can take a while; that is normal.

## If it runs slowly
Settings (title screen) > Graphics: Low renders at 60% size. Turn on Show FPS to measure.

## Release build
Create a release keystore, fill Keystore > Release in the preset, untick Export With Debug, and export an AAB if the Play Store needs it. Keep the keystore safe: you cannot update the app without it.
