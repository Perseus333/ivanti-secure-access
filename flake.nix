{
  description = "Ivanti Secure Access Client packaged for Nix";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { self, nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems =
        f: nixpkgs.lib.genAttrs systems (system: f (import nixpkgs { inherit system; config.allowUnfree = true; }));
    in
    {
      overlays.default = final: prev: {
        ivanti-cef = final.callPackage ./ivanti-cef.nix { };
        ivanti-secure-access = final.callPackage ./ivanti-secure-access.nix { cef = final.ivanti-cef; };
      };

      packages = forAllSystems (
        pkgs:
        let
          p = pkgs.extend self.overlays.default;
        in
        {
          inherit (p) ivanti-cef ivanti-secure-access;
          default = p.ivanti-secure-access;
        }
      );

      checks = forAllSystems (pkgs: {
        default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      });

      nixosModules.default = { ... }: {
        nixpkgs.overlays = [ self.overlays.default ];
        imports = [ ./module.nix ];
      };
    };
}
