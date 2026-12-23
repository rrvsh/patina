{
  pkgs,
  lib,
  rustPlatform,
  stdenv,
}:
let
  binaries =
    with pkgs;
    [
      fish
      openssh
      zmx
      tailscale
      curl
    ]
    ++ (
      if stdenv.hostPlatform.isDarwin then
        [ darwin.shell_cmds ]
      else
        [
          hostname
          procps
        ]
    );
in
rustPlatform.buildRustPackage {
  pname = "patina";
  version = (builtins.fromTOML (builtins.readFile ../rs/Cargo.toml)).package.version;
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../rs/src
      ../rs/tests
      ../rs/Cargo.toml
      ../rs/askama.toml
      ../rs/Cargo.lock
      ../py
      ../web
      ../pi
      ../package.json
    ];
  };
  cargoRoot = "rs";
  buildAndTestSubdir = "rs";
  cargoLock.lockFile = ../rs/Cargo.lock;
  nativeBuildInputs = [ pkgs.makeWrapper ];
  nativeCheckInputs = [
    pkgs.python3
    pkgs.nodejs_24
  ];
  postCheck = ''
    python3 -B -m unittest discover -s py
    node --experimental-strip-types --test pi/tests/*.test.ts web/tests/*.test.cjs
  '';
  postInstall = ''
    install -Dm644 py/thread.py "$out/share/patina/thread.py"
    cp -R pi web package.json "$out/share/patina/"
    makeWrapper ${pkgs.python3}/bin/python3 "$out/bin/zmx-thread" \
      --add-flags "$out/share/patina/thread.py" \
      --prefix PATH : "${lib.makeBinPath binaries}"
    wrapProgram "$out/bin/zmx-picker" --prefix PATH : "$out/bin:${lib.makeBinPath binaries}"
    wrapProgram "$out/bin/zmx-pickerd" \
      --prefix PATH : "$out/bin:${lib.makeBinPath binaries}" \
      ${lib.optionalString stdenv.hostPlatform.isLinux "--set ZMX_PICKER_SYSTEMD_RUN ${pkgs.systemd}/bin/systemd-run"} \
      --set ZMX_HTMX "${pkgs.callPackage ./htmx.nix { }}" \
      --set ZMX_FONT "${pkgs.cozette}/share/fonts/truetype/CozetteVector.ttf"
    ln -s zmx-pickerd "$out/bin/patina"
  '';
  meta.mainProgram = "patina";
}
