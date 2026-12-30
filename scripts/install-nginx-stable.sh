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
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
keyring=/usr/share/keyrings/nginx-archive-keyring.gpg
repo=/etc/apt/sources.list.d/nginx.list
preferences=/etc/apt/preferences.d/99nginx
echo "deb [signed-by=$keyring] https://nginx.org/packages/ubuntu ${VERSION_CODENAME:?} nginx" > "$tmp/nginx.list"
cat > "$tmp/99nginx" <<'PIN'
Package: *
Pin: origin nginx.org
Pin: release o=nginx
Pin-Priority: 900
PIN

for file in "$repo" "$preferences"; do
  if [[ ! -L "$file" && ! -e "$file" ]]; then
    continue
  fi
  if [[ -L "$file" || ! -f "$file" ]] || ! cmp -s "$tmp/${file##*/}" "$file"; then
    echo "Refusing to overwrite existing configuration: $file" >&2
    exit 1
  fi
done

apt-get update --error-on=any
apt-get install -y curl gnupg2 ca-certificates ubuntu-keyring

key=$tmp/nginx.key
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

install -Dm644 "$key" "$keyring"
if [[ ! -e "$repo" ]]; then
  install -m644 "$tmp/nginx.list" "$repo"
fi
if [[ ! -e "$preferences" ]]; then
  install -m644 "$tmp/99nginx" "$preferences"
fi

apt-get update --error-on=any
apt-get install -y nginx
