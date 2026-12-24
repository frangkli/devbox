# shellcheck shell=bash
timeout 90 systemctl is-system-running --wait
systemctl is-active tailscaled
systemctl is-active firewall
test -c /dev/net/tun

if [[ $(tailscale status --json | jq -r .BackendState) != NeedsLogin ]]; then
  echo "Tailscale isn't awaiting login. Check 'tailscale status'." >&2
  exit 1
fi

url=https://tailscale-devbox.int.exe.xyz
client=$(curl -fsS --max-time 12 "$url/metadata" |
  jq -er 'select(.tags == "tag:devbox") | .client_id | strings | select(length > 0)')
token=$(curl -fsS --max-time 12 "$url/token" |
  jq -er '.token | strings | select(length > 0)')

printf '%s\n' "$token" | /run/wrappers/bin/sudo -n tailscale up \
  --client-id="$client?ephemeral=false&preauthorized=true" \
  --id-token=file:/dev/stdin --advertise-tags=tag:devbox \
  --ssh --accept-dns=false --operator=frangkli --timeout=55s

tailscale status
