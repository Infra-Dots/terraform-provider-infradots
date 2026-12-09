#!/usr/bin/env bash
set -euo pipefail

PROVIDER_NAME="terraform-provider-infradots"
NAMESPACE="infra-dots"
VERSION="1.2.2"
SRC_PATH="./${PROVIDER_NAME}"

# Detect platform (e.g., linux_amd64, darwin_arm64)
OS=$(uname | tr '[:upper:]' '[:lower:]')
ARCH=$(uname -m)
case "$ARCH" in
  x86_64) ARCH="amd64" ;;
  aarch64) ARCH="arm64" ;;
  armv7l) ARCH="arm" ;;
esac
TARGET="${OS}_${ARCH}"

# Terraform local plugin install path
DEST_DIR="${HOME}/.terraform.d/plugins/local/${NAMESPACE}/infradots/${VERSION}/${TARGET}"

echo "📦 Installing ${PROVIDER_NAME} v${VERSION} for ${TARGET}"
echo "➡️  Destination: ${DEST_DIR}"

mkdir -p "${DEST_DIR}"

# Copy and make executable
cp "${SRC_PATH}" "${DEST_DIR}/${PROVIDER_NAME}"
chmod +x "${DEST_DIR}/${PROVIDER_NAME}"

echo "✅ Provider installed!"
echo ""
echo "Add this to your Terraform configuration:"
echo ""
echo "terraform {"
echo "  required_providers {"
echo "    infradots = {"
echo "      source  = \"local/${NAMESPACE}/${PROVIDER_NAME}\""
echo "      version = \"${VERSION}\""
echo "    }"
echo "  }"
echo "}"
echo ""
echo "Then run: terraform init"

