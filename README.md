# ivanti-secure-access

Nix flake packaging the Ivanti Secure Access Client (formerly Pulse Secure) for NixOS, plus its Chromium Embedded Framework (CEF) runtime.

## Usage

NixOS (flake):

```nix
{
  inputs.ivanti-secure-access.url = "github:Perseus333/ivanti-secure-access";

  outputs = { nixpkgs, ivanti-secure-access, ... }: {
    nixosConfigurations.host = nixpkgs.lib.nixosSystem {
      modules = [
        ivanti-secure-access.nixosModules.default
        {
          services.ivanti-secure-access.enable = true;
          networking.networkmanager.enable = true;
          nixpkgs.config.allowUnfree = true;
        }
      ];
    };
  };
}
```

Standalone build / overlay:

```sh
nix build github:Perseus333/ivanti-secure-access
nix run github:Perseus333/ivanti-secure-access
```

Or import `overlays.default` to get `pkgs.ivanti-secure-access` and `pkgs.ivanti-cef`.

## How it works

- `ivanti-cef.nix` downloads the vendor CEF 132 tarball and keeps only `Resources` and `Release` (`libcef.so` is hash-checked; it is not stripped or patched, otherwise the client's CEF detection breaks).
- `ivanti-secure-access.nix` downloads the vendor `.deb`, unpacks it, and applies `autoPatchelfHook` plus hardcoded path patches: `/usr/bin/gio`, `/usr/sbin/dmidecode`, `/sbin/ip`, `nmcli` and the startup scripts are redirected to Nix store paths and `/opt/*` wrappers.
- `module.nix` enables the system service and the UI. The client hardcodes `/opt/pulsesecure` and needs mutable state in `/var/lib/pulsesecure` and `/var/log/pulsesecure`, so the module creates those directories with `systemd.tmpfiles` and symlinks the read-only Nix store output into `/opt` at service start. Files the client rewrites at runtime (`dsOpenSSL`, `JUNS`) are copied into `/var/lib` first.

## Considerations

- **Unfree / binary only**: the client is proprietary and redistribution terms are unclear. The `.deb` is mirrored as a pinned GitHub release asset; the release and asset must never be deleted or replaced because the flake's FOD hash depends on the exact bytes. Remove on vendor request.
- **NixOS only**: the module symlinks into `/opt` and manages a systemd service, so it does not work on non-NixOS distros.
- **Requires NetworkManager**: `nmcli` is patched in for connection state detection.
- **Version pinned**: `25.1.0-b1399`. No auto-updates; bump `version`, both hashes and the mirror asset by hand.
- `dontStrip`/`dontPatchELF` are intentional for both CEF and the client: modifying the vendor binaries breaks the client's integrity/CEF checks.
- Not upstreamed to nixpkgs (unfree, `/opt` and mutable-state hacks).
