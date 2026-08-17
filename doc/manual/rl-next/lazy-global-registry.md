---
synopsis: The global flake registry is only fetched when it is actually needed
prs: []
---

The global flake registry (the [`flake-registry`](@docroot@/command-ref/conf-file.md#conf-flake-registry) setting, `https://channels.nixos.org/flake-registry.json` by default) is now only fetched if a symbolic flake identifier such as `nixpkgs` cannot be resolved by the `--override-flake`, user or system registries.
Previously, any registry lookup fetched the global registry (or refreshed it once the cached copy was older than `tarball-ttl`), even if an earlier registry already resolved the identifier.

In particular, on NixOS systems that have `nixpkgs=flake:nixpkgs` in the Nix search path and `nixpkgs` in the system registry (the `nixpkgs.flake.setNixPath` and `nixpkgs.flake.setFlakeRegistry` options), commands that use `<nixpkgs>`, such as `nix-shell`, no longer require network access to resolve it, and thus no longer stall on that lookup when `channels.nixos.org` is unreachable.

As a consequence, the global registry is no longer consulted for direct flake references (e.g. `github:NixOS/nixpkgs`) at all, so it can no longer redirect them.
The user and system registries and `--override-flake` still can.
