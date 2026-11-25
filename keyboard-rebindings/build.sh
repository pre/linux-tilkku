#!/usr/bin/env bash
# Builds the keyboard-rebindings package in build/ and downloads the keyd
# package that it depends on. See README.md.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
keyd_deb='keyd_2.5.0-5~debian202508121658~ubuntu24.04.1_amd64.deb'
keyd_sha256='0341ea1c08ea7df37c85286452b301f3b10a93e65e04926b822efa50f899d14d'
keyd_url="https://ppa.launchpadcontent.net/keyd-team/ppa/ubuntu/pool/main/k/keyd/$keyd_deb"

mkdir -p "$here/build"
rm -f "$here/build"/*.deb

curl -fsSL -o "$here/build/$keyd_deb" "$keyd_url"
echo "$keyd_sha256  $here/build/$keyd_deb" | sha256sum --check --quiet

dpkg-deb --build --root-owner-group "$here/package" "$here/build"

echo "Install with: sudo apt install $here/build/*.deb"
