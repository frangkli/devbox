# devbox

The Linux box I'm putting together for my coding agents. I usually have a dozen threads going at once, each in its own worktree. My [dotfiles](https://github.com/frangkli/dotfiles) live over there.

The image packs NixOS userspace for [exe.dev](https://exe.dev/). exe.dev supplies the kernel.

## Build it

On x86-64 Linux with Nix and flakes enabled, run this from the repo root:

```sh
nix build .#image -o result-image
```

`result-image` points to a Docker image archive. The build stays local and doesn't need a Docker daemon.

To check that Bash works before NixOS boots:

```sh
docker load < result-image
docker run --rm --network none devbox:local /bin/bash --version
```

exe.dev picks the SSH shell before NixOS creates the login user. After a restart, SSH can accept connections before `/run/current-system/sw/bin` is ready.

## Poke around

To build the system without packaging it:

```sh
nix build .#nixosConfigurations.devbox.config.system.build.toplevel
./result/sw/bin/python3 --version
```

`result` points to the built system in the Nix store. You can poke around in `result/sw/bin` without switching the machine you're on.

For a standalone root filesystem archive, run:

```sh
nix build .#nixosConfigurations.devbox.config.system.build.tarball -o result-rootfs
```

The archive lands at `result-rootfs/tarball/nixos-system-x86_64-linux.tar.xz`. The image build skips this step and uses the NixOS system directly.
