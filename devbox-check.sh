# Prints what's broken on this devbox. It changes nothing and ignores problems that clear up within 20 seconds.
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$UID}"
cd / # inside a project, these commands would test or download its pinned versions

look() {
  { mountpoint -q /build && [ -w /build/mbx ]; } || echo "/build isn't mounted or writable"
  [ "$(df --output=avail -BG / | tr -dc 0-9)" -ge 100 ] || echo "/ has under 100 GB free"
  [ "$(df --output=avail -BG /build | tr -dc 0-9)" -ge 20 ] || echo "/build has under 20 GB free"

  tailscale status --peers=false &>/dev/null || echo "Tailscale isn't connected"
  systemctl is-active -q docker || echo "Docker isn't running"
  systemctl is-active -q atop || echo "atop isn't recording"
  systemctl is-active -q lectern-https || echo "Lectern's HTTPS link isn't running"
  systemctl --user is-active -q lectern || echo "Lectern isn't running"
  # Nix keeps the programs its services need, but hand-installed services can lose theirs
  systemd-analyze --user --recursive-errors=no verify ~/.config/systemd/user/*.service 2>&1 | grep "is not executable"
  journalctl --user -q -u update-coding-agents --since -3d -g ^Finished -n 1 >/dev/null ||
    echo "The nightly tool update hasn't succeeded in 3 days"

  chrome=$(printf '%s\n' ~/.agent-browser/browsers/chrome-*/chrome | sort -V | tail -n 1)
  [ ! -e "$chrome" ] || env -u NIX_LD_LIBRARY_PATH timeout 20 "$chrome" --version &>/dev/null || echo "agent-browser's Chrome doesn't start"

  # T3 keeps the PATH it started with, so a new shell can work while agents don't
  pid=$(systemctl --user show -P MainPID t3code)
  [ "${pid:-0}" != 0 ] || { echo "T3 isn't running"; return; }
  path=$(sed -zn 's/^PATH=//p' "/proc/$pid/environ" | tr -d '\0')
  # Check packaged commands without starting servers or downloading toolchains.
  for tool in yq ast-grep hyperfine shellcheck shfmt actionlint git-lfs mergiraf \
    file xxd wget zip openssl perl tree bc lsof pstree fuser envsubst dig nslookup \
    sponge inotifywait socat postgres psql sqlite3 duckdb cmake ninja gdb protoc elan z3; do
    PATH=$path type -P "$tool" >/dev/null || echo "$tool is missing from T3's PATH"
  done
  for tool in node pnpm bun vp cargo claude codex agy agent-browser glen boat; do
    env -i HOME="$HOME" PATH="$path" timeout 20 "$tool" --version &>/dev/null || echo "$tool doesn't start in T3"
  done
  [[ $(PATH=$path type -P cargo) == */libexec/mbx/cargo ]] || echo "cargo skips mbx in T3"
}

problems=$(look)
if [ -n "$problems" ]; then
  sleep 20
  problems=$(look)
fi
echo "${problems:-All checks passed}"
[ -z "$problems" ]
