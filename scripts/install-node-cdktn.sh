#!/bin/sh
# Install Node.js (official nodejs.org build, signature-verified), then pnpm and
# the cdktn CLI as global npm packages.
# Inputs (Dockerfile ARGs): NODE_VERSION, PNPM_VERSION, CDKTN_VERSION
set -eux

: "${NODE_VERSION:?}" "${PNPM_VERSION:?}" "${CDKTN_VERSION:?}"

NODE_DIST="https://nodejs.org/dist/v$NODE_VERSION"
NODE_TARBALL="node-v$NODE_VERSION-linux-x64.tar.gz"

T="$(mktemp -d)"; cd "$T"
export GNUPGHOME="$T/gnupg"; mkdir -m 700 "$GNUPGHOME"
# The base image sets HOME=/home/laborant even for root build steps, so npm,
# pnpm and cdktn would leave root-owned caches there (~/.npm,
# ~/.terraform.d/plugin-cache) that laborant can't write. Give them a
# throwaway home that's deleted with $T.
export HOME="$T/home"; mkdir -p "$HOME"

curl -fsSLO "$NODE_DIST/$NODE_TARBALL"
curl -fsSLO "$NODE_DIST/SHASUMS256.txt.asc"
curl -fsSLo nodejs-keyring.kbx https://github.com/nodejs/release-keys/raw/HEAD/gpg/pubring.kbx

# The checksum list is signed by a Node.js releaser; gpgv fails unless the
# signature is good and made by a key in the official release keyring.
# --output writes only the signed content, so the checksums used below are
# exactly what was signed. (Keyring path must be absolute for gpgv.)
gpgv --keyring "$T/nodejs-keyring.kbx" --output SHASUMS256.txt < SHASUMS256.txt.asc
grep " $NODE_TARBALL\$" SHASUMS256.txt | sha256sum -c -

tar -xzf "$NODE_TARBALL" -C /usr/local --strip-components=1 --no-same-owner
node --version
npm --version

npm install -g "pnpm@$PNPM_VERSION" "cdktn-cli@$CDKTN_VERSION"
pnpm --version
cdktn --version

# Bash tab completion, lazy-loaded by bash-completion on first <TAB>.
# yargs picks the script flavour from $SHELL, so force bash.
mkdir -p /usr/local/share/bash-completion/completions
SHELL=/bin/bash CHECKPOINT_DISABLE=1 cdktn completion > /usr/local/share/bash-completion/completions/cdktn

# npm's cache lived in $HOME, so it goes away with $T
cd /; rm -rf "$T"
