# Lectern on Fugaku

The [user service](service.nix) starts at boot for `frangkli`. It reads checkouts under `~/workspace` and `~/.t3/projects`, plus notes in `~/workspace/notes`.

[Lectern](http://127.0.0.1:7777) has no login. Anyone on the host can access it.

To update, run `nix flake update lectern` from the repo root. Review the [upstream changes](https://github.com/frangkli/lectern), including `nix/package.nix` and `pnpm-lock.yaml`, and check that only Lectern changed in `flake.lock`.

Build and run the [VM test](test.nix) without switching the host.

```sh
nix build --no-link .#nixosConfigurations.fugaku.config.system.build.toplevel
nix flake check --no-update-lock-file
```

Stop any standalone server on port 7777 before deploying with `nixos-rebuild switch --sudo --flake .#fugaku`.

To restore the entire previous system generation, run `nixos-rebuild switch --sudo --rollback`. Private read history stays in `~/.local/state/lectern` by default.
