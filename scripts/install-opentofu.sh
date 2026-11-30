#!/bin/sh
# Install the OpenTofu binary from its GitHub release (signature-verified).
# Inputs (Dockerfile ARGs): TOFU_VERSION, OPENTOFU_FPR
set -eux

: "${TOFU_VERSION:?}" "${OPENTOFU_FPR:?}"

TOFU_URL="https://github.com/opentofu/opentofu/releases/download/v$TOFU_VERSION"
TOFU_TARBALL="tofu_${TOFU_VERSION}_linux_amd64.tar.gz"
TOFU_SUMS="tofu_${TOFU_VERSION}_SHA256SUMS"

T="$(mktemp -d)"; cd "$T"
export GNUPGHOME="$T/gnupg"; mkdir -m 700 "$GNUPGHOME"
# The base image sets HOME=/home/laborant even for root build steps, and tofu
# creates ~/.terraform.d when it runs. Keep it out of laborant's home.
export HOME="$T/home"; mkdir -p "$HOME"

curl -fsSLO "$TOFU_URL/$TOFU_TARBALL"
curl -fsSLO "$TOFU_URL/$TOFU_SUMS"
curl -fsSLO "$TOFU_URL/$TOFU_SUMS.gpgsig"
curl -fsSLo opentofu.asc https://get.opentofu.org/opentofu.asc

# Verify the checksum list is signed by the OpenTofu key, then check the
# tarball against it.
gpg --batch --import opentofu.asc
gpg --batch --status-fd 1 --verify "$TOFU_SUMS.gpgsig" "$TOFU_SUMS" \
  | grep -q "VALIDSIG.*$OPENTOFU_FPR"
grep " $TOFU_TARBALL\$" "$TOFU_SUMS" | sha256sum -c -

tar -xzf "$TOFU_TARBALL" -C /usr/local/bin --no-same-owner tofu
tofu version

# Bash tab completion, lazy-loaded by bash-completion on first <TAB>
mkdir -p /usr/local/share/bash-completion/completions
echo "complete -C /usr/local/bin/tofu tofu" > /usr/local/share/bash-completion/completions/tofu

cd /; rm -rf "$T"
