{
  description = "Ivanti Secure Access Client packaged for Nix";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

  outputs =
    { self, nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (
        pkgs:
        let
          ivanti-cef = pkgs.callPackage ./ivanti-cef.nix { };
          ivanti-secure-access = pkgs.callPackage ./ivanti-secure-access.nix { cef = ivanti-cef; };
        in
        {
          inherit ivanti-cef ivanti-secure-access;
          default = ivanti-secure-access;
        }
      );
    };
}
