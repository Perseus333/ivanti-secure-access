{
  description = "Ivanti Secure Access Client packaged for Nix";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { self, nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs systems (
          system:
          f (
            import nixpkgs {
              inherit system;
              config.allowUnfree = true;
              overlays = [ self.overlays.default ];
            }
          )
        );
    in
    {
      overlays.default = import ./overlay.nix;

      packages = forAllSystems (pkgs: {
        inherit (pkgs) ivanti-cef ivanti-secure-access;
        default = pkgs.ivanti-secure-access;
      });

      checks = forAllSystems (pkgs: {
        default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      });

      nixosModules.default = { ... }: {
        nixpkgs.overlays = [ self.overlays.default ];
        imports = [ ./module.nix ];
      };
    };
}
