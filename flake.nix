{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  outputs = { self, nixpkgs }:
  let
    system = "x86_64-linux";
    pkgs = import nixpkgs {
      inherit system;
      config.allowUnfree = true;
      config.android_sdk.accept_license = true;
    };
    android = pkgs.androidenv.composeAndroidPackages {
      platformVersions = [ "34" ];
      buildToolsVersions = [ "34.0.0" ];
      includeNDK = true;
      ndkVersions = [ "26.1.10909125" ];  # must match your Qt version, see Step 2
      includeEmulator = false;
    };
    fhs = pkgs.buildFHSEnv {
      name = "android-qt-env";
      targetPkgs = p: with p; [
        android.androidsdk jdk17 gradle cmake ninja gcc git gnumake perl zip unzip file which krb5 dbus
        python3 python3Packages.pip unzip zlib
        libGL fontconfig freetype libxkbcommon glib
        xorg.libX11 xorg.libxcb
      ];
      profile = ''
        export ANDROID_SDK_ROOT=${android.androidsdk}/libexec/android-sdk
        export ANDROID_HOME=$ANDROID_SDK_ROOT
        export ANDROID_NDK_ROOT=$ANDROID_SDK_ROOT/ndk/26.1.10909125
        export JAVA_HOME=${pkgs.jdk17}
      '';
      runScript = "bash";
    };
  in { devShells.${system}.default = pkgs.mkShell { shellHook = "exec ${fhs}/bin/android-qt-env"; }; };
}
