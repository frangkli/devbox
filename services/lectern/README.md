# Lectern

The [user service](service.nix) starts at boot for `frangkli`. It reads checkouts under `~/workspace` and `~/.t3/projects`, plus notes in `~/workspace/notes`.

In Tailscale, define `svc:lectern` on TCP 7777, grant access to readers, and approve the devbox as a host. Run `tailscale serve status` for the HTTPS URL.

[Lectern](http://127.0.0.1:7777) has no login. Anyone on the host or with access to the service can read the documents.

To update, run `nix flake update lectern` from the repo root. Review the [upstream changes](https://github.com/frangkli/lectern), including `nix/package.nix` and `pnpm-lock.yaml`, and check that only Lectern changed in `flake.lock`.

Build and run the [VM test](test.nix) without switching the host.

```sh
nix build --no-link .#nixosConfigurations.withLectern.config.system.build.toplevel
nix flake check --no-update-lock-file
```

Deploy with `nixos-rebuild switch --sudo --flake .#withLectern`. Rolling back with `nixos-rebuild switch --sudo --rollback` preserves read history in `~/.local/state/lectern`.
