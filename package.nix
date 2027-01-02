{ lib
, stdenv
, makeWrapper
, makeDesktopItem
, copyDesktopItems
, winePackages
  # Not called "wine", or callPackage would fill in the stable 11.0.
, winePackage ? (if lib.versionAtLeast winePackages.stable.version "11.21" then winePackages.stable else winePackages.unstable)
, coreutils
, findutils
, gnugrep
, gnused
, libx11
, libxrandr
, libnotify
, p7zip
, util-linux
, xdotool
, xwayland
, zenity
, fluidsynth
, soundfont-generaluser-gs
  # Where the game is kept, e.g. "$HOME/Games/Bogart2".
  # null: ~/.local/share/bogart-2
, gameFolder ? null
}:

let
  wrapperArgs = [
    "--set" "BOGART2_PACKAGED" "1"
    "--prefix" "PATH" ":" (lib.makeBinPath [
      winePackage coreutils findutils gnugrep gnused libnotify p7zip util-linux xdotool xwayland zenity fluidsynth
    ])
  ] ++ lib.optionals (gameFolder != null) [
    # Double quotes, so that $HOME in it works.
    "--run" ''export BOGART2_DIR="''${BOGART2_DIR:-${gameFolder}}"''
  ];
in
stdenv.mkDerivation {
  pname = "bogart-2";
  version = "1.0.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [ ./bogart-2 ./icon.png ./bars.c ./frame.c ./cover.c ];
  };

  nativeBuildInputs = [ makeWrapper copyDesktopItems ];
  buildInputs = [ libx11 libxrandr ];
  dontConfigure = true;
  buildPhase = ''
    runHook preBuild
    $CC -O2 -Wall -Wextra -o bars bars.c -lX11
    $CC -O2 -Wall -Wextra -shared -fPIC -o frame.so frame.c -ldl
    $CC -O2 -Wall -Wextra -o cover cover.c -lX11 -lXrandr
    runHook postBuild
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "bogart-2";
      desktopName = "Bogart 2: Return of Bogart";
      comment = "Bogart runs and jumps again";
      exec = "bogart-2 choose";
      icon = "bogart-2";
      categories = [ "Game" ];
      startupWMClass = "bogart 2 return of bogart.exe";
      actions.full = { name = "Play in Full Screen"; exec = "bogart-2 play"; };
      actions.window = { name = "Play in a Small Window"; exec = "bogart-2 window"; };
    })
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 bogart-2 $out/bin/bogart-2
    install -Dm644 icon.png $out/share/icons/hicolor/256x256/apps/bogart-2.png
    install -Dm755 bars $out/libexec/bogart-2/bars
    install -Dm755 frame.so $out/libexec/bogart-2/frame.so
    install -Dm755 cover $out/libexec/bogart-2/cover
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/bogart-2 ${lib.escapeShellArgs wrapperArgs} --set BOGART2_BARS $out/libexec/bogart-2/bars --set BOGART2_FRAME $out/libexec/bogart-2/frame.so --set BOGART2_COVER $out/libexec/bogart-2/cover --set BOGART2_SOUNDFONT ${soundfont-generaluser-gs}/share/soundfonts/GeneralUser-GS.sf2
  '';

  meta = {
    description = "Setup and launcher for Bogart 2: Return of Bogart (2006) with Wine; the game itself is not included";
    homepage = "https://github.com/KaleniG/bogart-2";
    license = lib.licenses.mit;
    mainProgram = "bogart-2";
    platforms = [ "x86_64-linux" ];
  };
}
