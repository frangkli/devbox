{ pkgs, lectern, user }:
pkgs.testers.runNixOSTest {
  name = "lectern";
  requiredFeatures.kvm = false; # exe.dev VMs have no nested virtualization.
  globalTimeout = 15 * 60;
  node.specialArgs = { inherit lectern; };
  nodes.machine = {
    imports = [ ./service.nix ];
    users.users.${user.name} = { inherit (user) isNormalUser uid home linger; };
    environment.systemPackages = [ pkgs.gitMinimal ];
    specialisation.without-lectern.configuration.systemd.user.services.lectern.enable = false;
  };

  testScript = ''
    url = "http://127.0.0.1:7777"
    home = "${user.home}"
    machine.wait_for_unit("user@${toString user.uid}.service")
    machine.wait_for_open_port(7777, addr="127.0.0.1")
    assert machine.succeed("ss -Hlnt 'sport = :7777' | awk '{print $4}'").strip() == "127.0.0.1:7777"

    machine.succeed(f"git init -q -b main {home}/workspace/first",
                    f"git init -q -b main {home}/.t3/projects/second",
                    f"mkdir {home}/workspace/notes")
    docs = {"workspace/first": "first/main", ".t3/projects/second": "second/main", "workspace/notes": "~notes"}
    for folder in docs:
        machine.succeed(rf"printf '%s\n' --- 'audience: owner' --- '# {folder}' > {home}/{folder}/doc.md")
    machine.succeed(f"touch -d @1700000000 {home}/workspace/first/doc.md",
                    f"chown -R ${user.name} {home}/workspace {home}/.t3")
    for folder, path in docs.items():
        machine.succeed(f"curl -fsS {url}/raw/{path}/doc.md | grep -Fxq '# {folder}'")

    machine.succeed(f"curl -fsS -X POST '{url}/read?doc=/first/main/doc.md&version=1700000000000'")
    state = f"{home}/.local/state/lectern/read/*.md"
    assert machine.succeed(f"stat -c '%U:%a' {state}").strip() == "${user.name}:600"
    check = f"curl -fsS {url}/raw/first/main/doc.md | cmp - {state}"

    for signal in ("INT", "KILL"):
        before = machine.get_unit_property("lectern.service", "NRestarts", user="${user.name}")
        code, output = machine.systemctl(f"kill --signal={signal} lectern.service", user="${user.name}")
        assert code == 0, output
        retry(lambda _: machine.get_unit_property("lectern.service", "NRestarts", user="${user.name}") != before)
        machine.wait_until_succeeds(check)

    machine.succeed("/run/booted-system/specialisation/without-lectern/bin/switch-to-configuration test")
    machine.wait_for_closed_port(7777, addr="127.0.0.1")
    machine.succeed(f"test -f {state}")
    machine.succeed("/run/booted-system/bin/switch-to-configuration test")
    machine.wait_until_succeeds(check)
  '';
}
