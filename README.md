# My NixOS configuration

## Description

This repo contains the flake configuration for my NixOS systems. Will always be a work in progress.

Currently the following systems are configured:

- `main`: My desktop gaming PC with an AMD Ryzen 5 5600X and an AMD Radeon RX 7800 XT
- `creative`: The Framework 12 (Intel Core Series) of my Girlfriend
- `think`: My laptop, a Lenovo Thinkpad X13
- `AIRNB0017`: My work laptop, a Dell Pro 14 Plus
- `homelab`: My homelab server, a Dell Optiplex Micro 3070 (Fritz!Box setup: [systems/homelab/README.md](systems/homelab/README.md))

## Creating a new system

To create a new system, run the following commands:

```bash
# on the new machine:
nixos-generate-config --no-filesystems --dir .

install_remote_system.sh <hostname> <user@host>
```

## To output any key set in the flake:

```bash
$ nix repl
nix-repl> :lf .
nix-repl> <key>
```