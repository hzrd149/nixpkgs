# nixpkgs — a collection of Nix packages and modules

A collection of Nix packages and NixOS modules for software I use.

## Packages

| Package | Description |
|---------|-------------|
| [cors-anywhere](https://github.com/Rob--W/cors-anywhere) | NodeJS reverse proxy that adds CORS headers |
| [imageproxy](https://github.com/willnorris/imageproxy) | Caching, resizing image proxy written in Go |

## Usage

Build a package:

```sh
nix build .#cors-anywhere
```

Run a package without installing:

```sh
nix run .#cors-anywhere
```

Or directly from GitHub:

```sh
nix run github:hzrd149/nixpkgs#cors-anywhere
nix run github:hzrd149/nixpkgs#imageproxy
```

## NixOS Module

Add this flake as a NixOS module input and enable the service:

```nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  inputs.my-nixpkgs.url = "github:hzrd149/nixpkgs";

  outputs = { self, nixpkgs, my-nixpkgs, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        my-nixpkgs.nixosModules.cors-anywhere
        {
          services.cors-anywhere = {
            enable = true;
            listenAddress = "127.0.0.1";
            port = 8080;
          };
        }
      ];
    };
  };
}
```

## Updating with nix-update

The [`nix-update`](https://github.com/Mic92/nix-update) tool can be used to update
the version of packages. For example, to update cors-anywhere:

```
nix-update cors-anywhere --flake --version=branch
```

## Integration tests

Integration tests can be run with:

```
nix flake check
```

A single test, e.g. for cors-anywhere:

```
nix build .#checks.x86_64-linux.cors-anywhere
```

Pass `--print-build-logs` for debugging failures.

## Adding a new package

1. Create `pkgs/<name>/default.nix` using `buildNpmPackage`, `buildGoModule`,
   `buildRustPackage`, or `stdenv.mkDerivation` as appropriate.
2. Add an entry in `default.nix`:
   ```nix
   <name> = pkgs.callPackage ./pkgs/<name> { };
   ```
3. (Optional) Create a NixOS module under `modules/<name>/default.nix` and add
   it to `modules/default.nix`.
4. (Optional) Add an integration test under `tests/<name>.nix` and wire it into
   `flake.nix` under `checks`.

## Binary cache

<!-- Replace with your Cachix cache name -->
[![Cachix Cache](https://img.shields.io/badge/cachix-hzrd149-blue.svg)](https://hzrd149.cachix.org)

## Structure

```
├── flake.nix              # flake: packages, modules, checks, options, lib
├── default.nix            # legacy non-flake entry point
├── pkgs/<name>/           # one directory per package
├── modules/<name>/        # NixOS modules
├── modules/default.nix    # aggregates all modules
├── modules/hardening.nix  # shared systemd hardening presets
├── tests/<name>.nix       # NixOS VM integration tests
├── print-options.nix      # exports module options as JSON
└── .github/workflows/     # CI: build + cachix, auto-update bot
```
