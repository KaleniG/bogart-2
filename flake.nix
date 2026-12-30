{
  description = "Bogart 2: Return of Bogart (2006), on today's Linux";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAll (pkgs: rec {
        bogart-2 = pkgs.callPackage ./package.nix { };
        default = bogart-2;
      });

      overlays.default = final: _prev: {
        bogart-2 = final.callPackage ./package.nix { };
      };

      # programs.bogart-2.enable = true;
      nixosModules.default = import ./nix/module.nix [ "environment" "systemPackages" ];
      homeManagerModules.default = import ./nix/module.nix [ "home" "packages" ];

      checks = forAll (pkgs: {
        build = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        shellcheck = pkgs.runCommand "shellcheck" { } ''
          ${pkgs.shellcheck}/bin/shellcheck ${./bogart-2} ${./make-zip}
          touch $out
        '';
      });
    };
}
