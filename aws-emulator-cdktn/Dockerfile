FROM ghcr.io/iximiuz/labs/rootfs:ubuntu-26-04
ARG LAB_USER=laborant

# The base image defaults to USER laborant; installs below need root.
USER root

# Packages from Ubuntu: socat for the S3 Control TLS proxy
RUN set -eux; \
    apt-get update; \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends socat; \
    rm -rf /var/lib/apt/lists/*

# Install AWS Emulator
ARG EMULATOR_VERSION=1.0.822
ARG EMULATOR_URL=https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS
ARG AWS_PUBLISHING_FPR=98BCF336A3BE53B734E967C52E5BF49BD940F624
ARG PACKAGE_FILE=aws-emulator_$EMULATOR_VERSION-1_amd64.deb

RUN --mount=type=bind,from=scripts,target=/tmp/scripts \
    sh /tmp/scripts/install-aws-emulator.sh

# Install AWS CLI v2
ARG AWS_CLI_VERSION
ARG AWS_CLI_FPR=FB5DB77FD5C118B80511ADA8A6310ACC4672475C

RUN --mount=type=bind,from=scripts,target=/tmp/scripts \
    --mount=type=bind,source=aws-cli.asc,target=/tmp/aws-cli.asc \
    sh /tmp/scripts/install-aws-cli.sh

# Install Node.js, pnpm and the cdktn CLI
ARG NODE_VERSION=24.22.3
ARG PNPM_VERSION=12.23.0
ARG CDKTN_VERSION=0.25.1

RUN --mount=type=bind,from=scripts,target=/tmp/scripts \
    sh /tmp/scripts/install-node-cdktn.sh

# Install OpenTofu
ARG TOFU_VERSION=1.13.10
ARG OPENTOFU_FPR=E3E6E43D84CB852EADB0051D0C0AF313E5FD9F80

RUN --mount=type=bind,from=scripts,target=/tmp/scripts \
    sh /tmp/scripts/install-opentofu.sh

# Point every shell at the emulator
COPY aws-emulator-profile.sh /etc/profile.d/aws-emulator.sh
RUN echo '[ -r /etc/profile.d/aws-emulator.sh ] && . /etc/profile.d/aws-emulator.sh' >> /etc/bash.bashrc

# Copy AWS Emulator Systemd Service file
COPY aws-emulator.service /etc/systemd/system/aws-emulator.service
RUN systemctl enable aws-emulator

# TLS proxy so S3 Control requests (000000000000.localhost) reach the emulator
# (https://github.com/aws/aws-emulator/issues/56)
COPY --chmod=0755 s3control-proxy.sh /usr/local/libexec/s3control-proxy
COPY s3control-proxy.service /etc/systemd/system/s3control-proxy.service
RUN systemctl enable s3control-proxy

# Restore the base image's default user
USER $LAB_USER
ENV HOME=/home/$LAB_USER

CMD ["/sbin/init"]
