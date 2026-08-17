#!/usr/bin/env bash

source ./common.sh

# The system registry is not writable in the NixOS test harness.
TODO_NixOS

# Test that the global registry is only fetched if it is actually
# needed, i.e. if none of the flag, user or system registries resolve
# the flake reference being looked up. Otherwise, e.g. a `nix-shell`
# on a system with `nixpkgs=flake:nixpkgs` in the Nix search path and
# a `nixpkgs` entry in the system registry would needlessly require
# network access.

requireGit

createFlake1

flake1Ref="git+file://$flake1Dir"

# A global registry that cannot be fetched. Fetching it fails
# immediately (without retries) because the file does not exist.
badGlobalRegistry="file://$TEST_ROOT/no-such-registry.json"

userRegistry="$TEST_HOME/.config/nix/registry.json"
systemRegistry="$NIX_CONF_DIR/registry.json"

# Sanity check: resolving a flake reference that isn't in any of the
# other registries has to consult the global registry, so it must fail.
expectStderr 1 nix flake metadata --flake-registry "$badGlobalRegistry" flake1 | grepQuiet "no-such-registry.json"

# Direct flake references never need the global registry.
[[ $(nix registry resolve --flake-registry "$badGlobalRegistry" "$flake1Ref") = "$flake1Ref" ]]

# Resolving via the flag registry must not fetch the global registry.
[[ $(nix eval --flake-registry "$badGlobalRegistry" --override-flake flake1 "$flake1Ref" flake1#number) = 123 ]]

# Same for `builtins.fetchTree`, which only consults the flag and
# global registries.
[[ $(nix eval --impure --flake-registry "$badGlobalRegistry" --override-flake flake1 "$flake1Ref" --expr 'builtins.pathExists (builtins.fetchTree "flake:flake1" + "/flake.nix")') = true ]]

# Resolving via the user registry must not fetch the global registry.
nix registry add flake1 "$flake1Ref"
[[ -e $userRegistry ]]
[[ $(nix registry resolve --flake-registry "$badGlobalRegistry" flake1) = "$flake1Ref" ]]
[[ $(nix eval --flake-registry "$badGlobalRegistry" flake1#number) = 123 ]]
nix flake metadata --json --flake-registry "$badGlobalRegistry" flake1 | jq -r .resolvedUrl | grepQuiet -F "$flake1Dir"
nix registry remove flake1

# Resolving via the system registry must not fetch the global registry.
nix registry add --registry "$systemRegistry" flake1 "$flake1Ref"
[[ $(nix registry resolve --flake-registry "$badGlobalRegistry" flake1) = "$flake1Ref" ]]
[[ $(nix eval --flake-registry "$badGlobalRegistry" flake1#number) = 123 ]]

# The same holds for `flake:` entries in the Nix search path, also
# with the legacy CLI.
[[ $(nix-instantiate --eval --flake-registry "$badGlobalRegistry" -I flake1=flake:flake1 -E 'builtins.pathExists (<flake1> + "/flake.nix")') = true ]]
expectStderr 1 nix-instantiate --eval --flake-registry "$badGlobalRegistry" -I flake2=flake:flake2 -E '<flake2>' | grepQuiet "no-such-registry.json"

rm "$systemRegistry"
