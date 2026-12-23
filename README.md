# devbox

The Linux box I'm putting together for my coding agents. I usually have a dozen threads going at once, each in its own worktree. My [dotfiles](https://github.com/frangkli/dotfiles) live over there.

The image packs NixOS userspace for [exe.dev](https://exe.dev/). exe.dev supplies the kernel.

## Provision a devbox

Set up the [Tailscale workload identity federation integration](https://exe.dev/docs/integrations-tailscale-wif) as `tailscale-devbox` with `tag:devbox`. Leave it unattached.

Choose an unused [VM name](https://exe.dev/docs/faq/vm-name-reuse). Replace `manifest_digest` with the 64 hex digits of a trusted image that includes `/bin/join-tailnet`:

```sh
vm=my-devbox
ssh exe.dev new --name="$vm" --pool=default \
  --image=ghcr.io/frangkli/devbox@sha256:manifest_digest
```

Once the VM accepts SSH connections, attach the integration and join the tailnet:

```sh
ssh exe.dev int attach tailscale-devbox "vm:$vm" --for 5m
ssh "$vm.exe.xyz" /bin/join-tailnet
```

`join-tailnet` waits up to 90 seconds for NixOS to finish booting. The grant expires automatically after five minutes. The VM keeps its Tailscale identity across reboots.

From a personal device on the tailnet with MagicDNS enabled, connect with `ssh frangkli@my-devbox` using the name you chose.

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

## Optional services

The `withLectern` configuration adds [Lectern](services/lectern/), a local document reader, to the base devbox.
