{
  description = "Patina — terminal and web access to live Pi sessions";
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      each = nixpkgs.lib.genAttrs [
        "aarch64-darwin"
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
      ];
      forSystem = system: nixpkgs.legacyPackages.${system};
    in
    {
      packages = each (system: {
        default = (forSystem system).callPackage ./nix/package.nix { };
      });
      devShells = each (system: {
        default = (forSystem system).callPackage ./nix/devshell.nix { };
      });
      checks = each (system: {
        inherit (self.packages.${system}) default;
      });
      homeManagerModules.default = import ./nix/home-manager.nix self;
    };
}
