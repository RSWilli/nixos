#!/usr/bin/env bash
# Prints, per host, the packages the host would compile itself because they are not in a binary cache:
# "<host> <pname>" lines. Trivial derivations (config files, units, wrappers) have no src and are skipped,
# fixed-output derivations are downloads.
set -euo pipefail

for host in $(nix eval --json .#nixosConfigurations --apply builtins.attrNames | jq -r '.[]'); do
  drvs=$(nix build --dry-run ".#nixosConfigurations.$host.config.system.build.toplevel" 2>&1 >/dev/null |
    sed -n '/will be built:$/,/will be fetched/p' | grep -o '/nix/store/[^ ]*\.drv' || true)
  [ -z "$drvs" ] && continue
  # shellcheck disable=SC2086
  nix derivation show $drvs | jq -r --arg host "$host" '
    (.derivations // .)[] | . as $d | (($d.env // {}) + ($d.structuredAttrs // {})) as $e
    | select(($e.src // $e.srcs // null) != null and ($e.outputHash // null) == null)
    | "\($host) \($e.pname // $d.name)"'
done | sort -u
