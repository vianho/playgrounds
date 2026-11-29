#!/bin/sh
# Download, verify and install the AWS Emulator .deb.
# Inputs (Dockerfile ARGs): EMULATOR_URL, PACKAGE_FILE, AWS_PUBLISHING_FPR
set -eux

: "${EMULATOR_URL:?}" "${PACKAGE_FILE:?}" "${AWS_PUBLISHING_FPR:?}"

T="$(mktemp -d)"; cd "$T"
export GNUPGHOME="$T/gnupg"; mkdir -m 700 "$GNUPGHOME"

curl -fsSLO "$EMULATOR_URL/$PACKAGE_FILE"
curl -fsSLO "$EMULATOR_URL/$PACKAGE_FILE.sig"
curl -fsSLo aws-publishing.asc https://downloads.aws.com/keys/gpg/current.asc

gpg --batch --import aws-publishing.asc
gpg --batch --status-fd 1 --verify "$PACKAGE_FILE.sig" "$PACKAGE_FILE" \
  | grep -q "VALIDSIG.*$AWS_PUBLISHING_FPR"

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y "./$PACKAGE_FILE"
aws-emulator -v

cd /; rm -rf "$T"
