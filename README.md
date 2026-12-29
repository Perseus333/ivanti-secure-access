# ivanti-secure-access

Nix flake packaging the Ivanti Secure Access Client (formerly Pulse Secure) for NixOS, plus its Chromium Embedded Framework (CEF) runtime.

## Usage

### NixOS (`system.nix`, stable):

```nix
# system.nix
let
  # For demonstration purposes; prefer a ‘Nix input pinner’ in real world uses
  # since these URLs are not stable over time
  inputs = {
    nixpkgs = fetchTarball "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
    ivanti-secure-access = fetchTarball "https://github.com/Perseus333/ivanti-secure-access/archive/refs/heads/main.tar.gz";
  };
in
import "${inputs.nixpkgs}/nixos" {
  configuration = {
    imports = [
      (import "${inputs.ivanti-secure-access}/module.nix")
    ];

    nixpkgs = {
      config.allowUnfree = true; # or be more targeted with allowUnfreePredicate
      overlays = [
        (import "${inputs.ivanti-secure-access}/overlay.nix")
      ];
    };

    services.ivanti-secure-access.enable = true;
    networking.networkmanager.enable = true;
  };
}
```

### NixOS (`flake.nix`, experimental):

```nix
{
  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
    ivanti-secure-access.url = "github:Perseus333/ivanti-secure-access";
  };

  outputs = { nixpkgs, ivanti-secure-access, ... }: {
    nixosConfigurations.host = nixpkgs.lib.nixosSystem {
      modules = [
        ivanti-secure-access.nixosModules.default
        {
          services.ivanti-secure-access.enable = true;
          networking.networkmanager.enable = true;
          nixpkgs = {
            config.allowUnfree = true;
            overlays = [
              ivanti-secure-access.overlays.default
            ];
          };
        }
      ];
    };
  };
}
```

Or import `overlays.default` to get `pkgs.ivanti-secure-access` and `pkgs.ivanti-cef`.

## How it works

- `ivanti-cef.nix` fetches CEF 132 from the vendor and keeps `Resources` and `Release` (`libcef.so` is hash-checked).
- `ivanti-secure-access.nix` unpacks the `.deb`, runs `autoPatchelfHook`, and patches hardcoded paths (`gio`, `dmidecode`, `ip`, `nmcli`, startup scripts) to Nix store paths and `/opt/*` wrappers.
- `module.nix` links the store output into `/opt/pulsesecure`, copying runtime-mutable files (`dsOpenSSL`, `JUNS`) into `/var/lib/pulsesecure` without overwriting existing state.
- The service is not started at boot. D-Bus activation starts it when `pulseUI` connects, and a timer stops it once no `pulseUI` process and no `tun0` VPN interface remain.

## Considerations

- **Proprietary / unfree**: binary-only client with unclear redistribution terms, so it cannot be upstreamed to nixpkgs; the MIT license covers only the Nix code. `.deb` package in releases must remain unchanged, binary will be removed on vendor request.
- **NixOS only**: relies on `/opt` symlinks and a systemd service.
- **NetworkManager required**: `nmcli` is patched in for connection detection.
- **Version pinned**: `25.1.0-b1399`, unlikely to be updated; path patches are version-specific and fail the build on different binaries.
- **Persistent state**: persist `/var/lib/pulsesecure` on impermanent roots.
- `dontStrip`/`dontPatchELF` are intentional: modifying the vendor binaries breaks CEF/integrity checks.
