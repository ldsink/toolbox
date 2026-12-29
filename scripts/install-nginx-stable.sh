#!/usr/bin/env bash
set -eo pipefail

if (( EUID != 0 )); then
  echo "Please run as root" >&2
  exit 1
fi

# shellcheck source=/dev/null
source /etc/os-release
if [[ "$ID" != ubuntu ]]; then
  echo "Only Ubuntu is supported" >&2
  exit 1
fi

# https://nginx.org/en/linux_packages.html#Ubuntu
apt-get install -y curl gnupg2 ca-certificates lsb-release ubuntu-keyring

key=$(mktemp)
trap 'rm -- "$key"' EXIT
curl -fsSL https://nginx.org/keys/nginx_signing.key | gpg --batch --dearmor > "$key"

# Verify the complete set before replacing the trusted keyring.
expected='573BFD6B3D8FBC641079A6ABABF5BD827BD9BF62
8540A6F18833A80E9C1653A42FD21310B49F6B46
9E9BE90EACBCDE69FE9B204CBCDCD8A38D88A2B3'
fingerprints=$(gpg --batch --no-keyring --with-colons --show-keys "$key" |
  awk -F: '$1 == "pub" { primary = 1 } $1 == "fpr" && primary { print $10; primary = 0 }' |
  LC_ALL=C sort)
if [[ "$fingerprints" != "$expected" ]]; then
  echo "Unexpected nginx signing keys. Check the official fingerprints." >&2
  exit 1
fi

codename=$(lsb_release -cs)
keyring=/usr/share/keyrings/nginx-archive-keyring.gpg
install -Dm644 "$key" "$keyring"
echo "deb [signed-by=$keyring] https://nginx.org/packages/ubuntu $codename nginx" > /etc/apt/sources.list.d/nginx.list

cat > /etc/apt/preferences.d/99nginx <<'PIN'
Package: *
Pin: origin nginx.org
Pin: release o=nginx
Pin-Priority: 900
PIN

apt-get update --error-on=any
apt-get install -y nginx
