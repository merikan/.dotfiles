# Nix Configuration

Official Nix (NixOS/nix-installer), plus the tools I install with it.

## Files

- `nix.conf` - turns on `nix-command` and `flakes`, linked to `~/.config/nix/nix.conf` by dotbot
- `flake.nix` - the tools in my Nix profile (`devenv`, `bashInteractive`)
- `flake.lock` - the nixpkgs version those tools come from, committed so they stay put until I upgrade

## Install and upgrade Nix

- `mise run nix:install` - install official Nix with flakes turned on
- `mise run nix:upgrade` - upgrade Nix itself (`sudo -i nix upgrade-nix`)

## Tools

- `mise run nix:tools:install` - install the flake into the profile (first time)
- `mise run nix:tools:sync` - rebuild the profile from `flake.nix` and `flake.lock`, after adding a tool to the `paths` list
- `mise run nix:tools:update` - move `flake.lock` to the latest nixpkgs, install it, and show what changed

Commit `flake.lock` after an update. All tools share one nixpkgs version, so they upgrade together. To hold one tool back, give it its own nixpkgs input in `flake.nix`.

Undo an upgrade with `nix profile rollback`, and list earlier versions with `nix profile history`.

First-time setup, which replaces tools installed one by one with `nix profile add nixpkgs#...`:

```sh
nix profile remove devenv bashInteractive
mise run nix:tools:install
```
