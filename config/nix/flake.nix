{
  description = "Nix tools installed into my user profile";

  # Same channel the profile used before (flake:nixpkgs -> nixpkgs-unstable)
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      systems = [ "aarch64-darwin" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: {
        default = pkgs.buildEnv {
          name = "nix-tools";
          paths = with pkgs; [
            bashInteractive
            devenv
          ];
        };
      });
    };
}
