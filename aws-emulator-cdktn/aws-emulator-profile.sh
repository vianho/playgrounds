# Point the AWS CLI and SDKs at the local AWS Emulator.
# Sourced by login shells (/etc/profile.d) and interactive non-login shells
# such as the IDE terminal (/etc/bash.bashrc).

export AWS_ENDPOINT_URL=https://127.0.0.1:9297
export AWS_SHARED_CREDENTIALS_FILE=~/.aws/emulator/9297/emulator_credentials
export AWS_CONFIG_FILE=~/.aws/emulator/9297/config
export AWS_CA_BUNDLE=~/.aws/emulator/9297/ca.pem
export AWS_EC2_METADATA_DISABLED=true
export AWS_DISABLE_HOST_PREFIX_INJECTION=true
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1

# Env credentials override the credentials file, so drop any real ones.
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE

# Make cdktn run OpenTofu instead of terraform.
export TERRAFORM_BINARY_NAME=tofu
