{ pkgs }:
pkgs.mkShell {
  packages = with pkgs; [
    cargo
    rustc
    rustfmt
    clippy
    python3
    nodejs_24
    just
    jq
    nixfmt
    fish
    openssh
    zmx
    tailscale
  ];
  ZMX_HTMX = pkgs.callPackage ./htmx.nix { };
  ZMX_FONT = "${pkgs.cozette}/share/fonts/truetype/CozetteVector.ttf";
}
