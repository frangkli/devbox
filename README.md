# devbox

The Linux box I'm putting together for my coding agents. I usually have a dozen threads going at once, each in its own worktree. My [dotfiles](https://github.com/frangkli/dotfiles) live over there.

So far this builds the NixOS userspace for [exe.dev](https://exe.dev/). There's no VM image yet.

## Build it

On x86-64 Linux with Nix and flakes enabled, run this from the repo root:

```sh
nix build .#nixosConfigurations.devbox.config.system.build.toplevel
./result/sw/bin/python3 --version
```

`result` points to the built system in the Nix store. You can poke around in `result/sw/bin` without switching the machine you're on.
