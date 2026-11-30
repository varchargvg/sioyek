Sioyek for Android (fork)
An Android build of Sioyek, the keyboard-driven PDF viewer for textbooks and research papers. This fork focuses on getting the Android port building from the command line and working with hardware (Bluetooth) keyboards.

Status: early, experimental. Tested on one Android tablet with a Bluetooth keyboard. Expect rough edges.

What this fork changes
Hardware keyboard bindings work on Android. The Android path setup never pointed Sioyek at a keybindings file, so the keymap was empty and every key was ignored. The app now copies the embedded keys.config into its data folder at startup and loads it, along with an optional keys_user.config in the same folder.
Build instructions for a terminal-only workflow (including NixOS), below.
See the commit history for the exact changes. Everything else follows upstream.

Install
Download the APK from the Releases page.
Install it:
adb install -r sioyek-android-arm64-*.apk
or copy it to the device and open it (you may need to allow installs from unknown sources).
Grant file access so Sioyek can read your PDFs. Open Android Settings, then Apps, Sioyek, then "All files access". From a computer:
adb shell appops set info.sioyek.sioyek MANAGE_EXTERNAL_STORAGE allow
Release APKs are ARM64 only (arm64-v8a) and may be debug-signed. A debug-signed build can't be updated over a build signed with a different key, so uninstall first if an update is refused.

Using a hardware keyboard
Pair the keyboard in Android's Bluetooth settings and open Sioyek. The default bindings from upstream's keys.config apply, for example j/k to scroll and o to open a document.

To customize, put your overrides in keys_user.config in the app's data folder. The format is the same as upstream's.

Build from source
Versions below match what the project's CI workflow (.github/workflows/android.yml) uses. Check that file if anything here is out of date.

Requirements

Qt 6.7.2 for Android (android_arm64_v8a) plus the matching desktop host tools (installable with aqtinstall)
Qt modules: qtmultimedia, qtspeech (and qtshadertools if the Multimedia module asks for it)
Android SDK platform 34, build-tools 34.0.0, NDK 26.1.10909125
JDK 17, make, perl, zip, git
Steps

git clone --recursive https://github.com/varchargvg/sioyek
cd sioyek

# 1. Install Qt
pip install aqtinstall
aqt install-qt linux android 6.7.2 android_arm64_v8a --autodesktop \
  --modules qtmultimedia qtspeech --outputdir ~/Qt

# 2. Environment
export QT_ANDROID=~/Qt/6.7.2/android_arm64_v8a
export QT_HOST=~/Qt/6.7.2/gcc_64
export ANDROID_SDK_ROOT=/path/to/android-sdk
export ANDROID_NDK_ROOT=$ANDROID_SDK_ROOT/ndk/26.1.10909125

# 3. Build MuPDF for ARM64
cd mupdf && make generate
$ANDROID_NDK_ROOT/ndk-build -j4 \
  APP_BUILD_SCRIPT=platform/java/Android.mk \
  APP_PROJECT_PATH=build/android \
  APP_PLATFORM=android-21 APP_ABI=arm64-v8a APP_OPTIM=release
cd ..
mkdir -p libs
cp mupdf/build/android/libs/arm64-v8a/libmupdf_java.so libs/

# 4. OpenSSL for Android
git clone --depth 1 https://github.com/KDAB/android_openssl.git /tmp/android_openssl
cp /tmp/android_openssl/ssl_3/arm64-v8a/lib{crypto,ssl}_3.so libs/

# 5. Build Sioyek
mkdir -p build-android && cd build-android
$QT_ANDROID/bin/qmake ../pdf_viewer_build_config.pro \
  -spec android-clang ANDROID_ABIS=arm64-v8a CONFIG+=release
make -j4
make install INSTALL_ROOT=$PWD/android-build
cd ..

# 6. Package the APK
SETTINGS=$(find build-android -name '*deployment-settings.json' -print -quit)
$QT_HOST/bin/androiddeployqt --input "$SETTINGS" \
  --output "$PWD/build-android/android-build" \
  --android-platform android-34 --apk "$PWD/sioyek-arm64.apk"
The packaged APK ends up under build-android/android-build/build/outputs/apk/.

Notes for NixOS
Qt's prebuilt Android toolchain and Gradle's downloaded binaries expect a standard Linux filesystem, so run the build inside a buildFHSEnv. The environment needs the Android SDK/NDK, JDK 17, gnumake, perl, zip, unzip, file, which, krb5 and dbus (the last two for Qt's qmlimportscanner). If Gradle complains about a read-only SDK, copy the SDK to a writable folder and point ANDROID_SDK_ROOT there.

Debugging
adb logcat | grep -iE "qt|sioyek"
adb shell dumpsys input | grep -A12 -i keyboard    # is the keyboard recognized?
Known limitations
ARM64 only; debug-signed unless a release says otherwise.
The app logs Could not get storage permission at startup. It checks the legacy WRITE_EXTERNAL_STORAGE permission, which newer Android versions never grant, so the message is expected. All-files access (above) is what matters.
The app still starts in touch mode on Android. Automatically switching modes when a keyboard is attached is not implemented.
Not tested on other devices or Android versions.
Credits and license
Sioyek is created by ahrm. This fork keeps upstream's license; see LICENSE. This is an unofficial fork and is not affiliated with the upstream project.
