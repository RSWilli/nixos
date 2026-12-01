---
name: nixos-stateversion-upgrade
description: Check whether `system.stateVersion` / `home.stateVersion` in a NixOS flake can be bumped.
---

# NixOS stateVersion upgrade

`stateVersion` freezes defaults that affect on-disk state (database major versions, data dirs, users). Bumping it can break services on the next deploy, so prove what changes before editing.

## Rules

- Target only a **released** version (`YY.05` / `YY.11`). Unstable reports the *next* one, and its gates aren't final.
- Don't touch `flake.lock` or build full systems unless asked. Evaluating `drvPath` is enough.
- Don't wipe or migrate data yourself. Give the user the commands.

## Steps

1. **Inventory:** `grep -rn stateVersion --include='*.nix' .`, the hosts, and `config.system.nixos.release` of the pinned nixpkgs.
2. **Find the gates** between the current and the target version in the pinned sources (`inputs.nixpkgs.outPath`, `inputs.home-manager.outPath`):
   ```bash
   grep -rnE 'stateVersion "[0-9.]+"' $NIXPKGS/nixos/modules
   grep -rnE 'stateVersion "[0-9.]+"|since = "[0-9.]+"' $HM/modules
   ```
3. **Prove it per host** with [scripts/stateversion-diff](scripts/stateversion-diff). Run it from the flake root, before editing anything:
   ```bash
   <skill-dir>/scripts/stateversion-diff --system 26.11 --home 26.11 [host...]
   ```
   It evaluates each host with and without the override (no build) and prints only what differs: `identical`, or the package changes, the root-cause derivations with a diff per changed attribute, new downloads, and a count of derivations that changed only as a consequence. `--extra module.nix` tries an extra module, such as a package override. `--help` describes the format.
   Name config-only changes to the user. Stateful ones (data dirs, database majors, users) need either a migration or an explicit pin of the old value; ask which.
4. **Apply:** edit the stateVersion lines, format, and evaluate every host.
5. **Report:** per host, old → new and what changed; then what was evaluated, built, deployed, and what is unverified.
