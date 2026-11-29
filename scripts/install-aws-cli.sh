#!/bin/sh
# Download, verify and run the AWS CLI v2 install script (system-wide).
# Inputs (Dockerfile ARGs): AWS_CLI_FPR, AWS_CLI_VERSION (optional, empty = latest)
# Expects the AWS CLI public key at /tmp/aws-cli.asc (bind-mounted by the Dockerfile).
set -eux

: "${AWS_CLI_FPR:?}"

T="$(mktemp -d)"; cd "$T"
export GNUPGHOME="$T/gnupg"; mkdir -m 700 "$GNUPGHOME"

curl -fsSLo install.sh     https://awscli.amazonaws.com/v2/install.sh
curl -fsSLo install.sh.sig https://awscli.amazonaws.com/v2/install.sh.sig

gpg --batch --import /tmp/aws-cli.asc
gpg --batch --status-fd 1 --verify install.sh.sig install.sh \
  | grep -q "VALIDSIG.*$AWS_CLI_FPR"

bash install.sh --system --quiet ${AWS_CLI_VERSION:+--version "$AWS_CLI_VERSION"}
aws --version

cd /; rm -rf "$T"
