# Point the AWS CLI and SDKs at the local AWS Emulator.
# Sourced by login shells (/etc/profile.d) and interactive non-login shells
# such as the IDE terminal (/etc/bash.bashrc).

export AWS_ENDPOINT_URL=https://127.0.0.1:9297
export AWS_SHARED_CREDENTIALS_FILE=~/.aws/emulator/9297/emulator_credentials
export AWS_CONFIG_FILE=~/.aws/emulator/9297/config
# The emulator's CA + the S3 Control proxy's CA (rebuilt post emulator start - refer to aws-emulator.service)
export AWS_CA_BUNDLE=~/.aws/emulator/ca-bundle.pem
# S3 Control goes through the local TLS proxy: the SDK sends it to
# 000000000000.localhost:9298 (see aws/aws-emulator#56)
export AWS_ENDPOINT_URL_S3_CONTROL=https://localhost:9298
export AWS_EC2_METADATA_DISABLED=true
export AWS_DISABLE_HOST_PREFIX_INJECTION=true
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1

# Env credentials override the credentials file, so drop any real ones.
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE

# Make cdktn run OpenTofu instead of terraform.
export TERRAFORM_BINARY_NAME=tofu
