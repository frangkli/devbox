# devbox

I run coding agents in separate Git worktrees on one VM. This image provides NixOS userspace, [exe.dev](https://exe.dev/) supplies the kernel, and my [dotfiles](https://github.com/frangkli/dotfiles/tree/dotfile/devbox) configure Bash and Git.

## Provision a devbox

### Create the VM

Choose an unused [VM name](https://exe.dev/docs/faq/vm-name-reuse). Replace `manifest_digest` with the 64 hex digits of a trusted image containing `/bin/join-tailnet`.

```sh
vm=my-devbox
ssh exe.dev new --name="$vm" --pool=default \
  --image=ghcr.io/frangkli/devbox@sha256:manifest_digest
```

### Join the tailnet

Create the [Tailscale integration](https://exe.dev/docs/integrations-tailscale-wif) as `tailscale-devbox` with `tag:devbox`. Attach it once SSH is ready.

```sh
ssh exe.dev int attach tailscale-devbox "vm:$vm" --for 5m
ssh "$vm.exe.xyz" /bin/join-tailnet
```

[`join-tailnet`](join-tailnet.sh) waits up to 90 seconds for NixOS to boot. The five-minute grant expires automatically. The VM's identity survives reboots.

With MagicDNS, use `ssh "$vm"` on the tailnet, or `ssh "frangkli@$vm"` if your local username differs.

## Development setup

### Python

The image includes Python 3, `uv` and `uvx`. In a uv project, `uv run` automatically creates and syncs `.venv` using `pyproject.toml` and `uv.lock`. Use `uvx` to run one-off tools in isolation from the project.

### Rust

The image includes rustup, GCC for C and C++, GNU binutils, Make and pkg-config. Set up stable once per account outside a checkout.

```sh
rustup toolchain install stable --profile minimal --component rustfmt,clippy,rust-analyzer
rustup default stable
```

Update stable with `rustup update stable`. A project's `rust-toolchain.toml` overrides the default. Run `rustup toolchain install` in that checkout.

Plain `cargo` runs through [mbx](https://github.com/jdx/mr-boxington), which shares finished builds between worktrees and queues compiles across agents. Projects need no changes. Each `target` becomes a link into `/build`, an XFS volume that lets worktrees share disk blocks. [`rust-builds.nix`](rust-builds.nix) has the settings.

- `mbx cache stats` shows what's using space.
- `CARGO_PROFILE_DEV_DEBUG=full cargo build` brings back variable names for a debugger.
- `/run/current-system/sw/bin/cargo` skips mbx.
- **`Permission denied` from every cargo command?** `/build` isn't mounted. Run `sudo systemctl restart build-volume`.
- **Resized the disk?** `/build` is sized to 30% of it on first boot. Delete `/var/lib/build.xfs` and reboot to size it again. It only holds build output.

## Build and verify locally

Run the builds from the repo root on x86-64 Linux with Nix flakes enabled.

### Build the image

Nix packages the system directly into a Docker archive. No Docker daemon or separate root filesystem archive is required.

```sh
nix build .#image -o result-image
```

### Check Bash before NixOS boots

exe.dev picks the SSH shell before NixOS creates the login user. Test Bash directly from the image.

```sh
docker load < result-image
docker run --rm --pull never --network none --read-only devbox:local /bin/bash --version
```

The [publish workflow](.github/workflows/image.yml) also checks the boot files before pushing to GHCR.

**Missing commands after a restart?** SSH may be available before `/run/current-system/sw/bin`. Reconnect once boot finishes.

### Inspect the system

Inspect `result/sw/bin` without building the image or switching the host.

```sh
nix build .#nixosConfigurations.devbox.config.system.build.toplevel
./result/sw/bin/python3 --version
./result/sw/bin/uv --version
./result/sw/bin/uvx --version
./result/sw/bin/rustup --version
```

### Export a standalone root filesystem

```sh
nix build .#nixosConfigurations.devbox.config.system.build.tarball -o result-rootfs
```

The archive is at `result-rootfs/tarball/nixos-system-x86_64-linux.tar.xz`.

## Update a devbox

[Join the tailnet](#join-the-tailnet) first, or the switch fails when it reaches Lectern's HTTPS link.

```sh
nh os switch .#devbox && devbox-check
```

Run [`devbox-check`](devbox-check.sh) after a T3 update or reboot too. It prints what's broken, or `All checks passed`, and changes nothing. When you add or remove a tool or service, update the lists in the script.

**Tools don't start in T3?** T3 keeps the PATH it started with. Once agents are idle, run `t3 service restart`.

## Find what slowed it down

[`monitoring.nix`](monitoring.nix) keeps a week of every process in atop and 30 days of machine totals in sysstat.

```sh
sudo atop -r 20270115 -b 1430 # t steps forward, d shows disk use
sar -u                        # CPU today, or -d for disk and -q PSI for pressure
```

## Services

[Lectern](services/lectern/) is a local document reader. Its HTTPS link works once you approve the devbox as a host in Tailscale.
