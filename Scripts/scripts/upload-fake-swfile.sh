#!/usr/bin/env bash
#
# Upload a fake software file to the swrollout /v1/swfile/upload endpoint.
#
# Body matches UploadFileToS3Request:
#   file (base64), keys (map), name, description, user, timestamp, md5,
#   tar_gz_filename, release_tag
#
# Usage:
#   GNAT_KEY=yourkey ./upload-fake-swfile.sh
#
# Override any default with an env var, e.g.:
#   GNAT_KEY=abc HOST=localhost:8443 ./upload-fake-swfile.sh

set -euo pipefail

# --- Config (override via env) ---------------------------------------------
HOST="${HOST:-dgh-swrollout.dishanywhere.com:443}"
ENDPOINT="${ENDPOINT:-https://${HOST}/swrollout/v1/swfile/upload}"
GNAT_KEY="${GNAT_KEY:?Set GNAT_KEY, e.g. GNAT_KEY=abc123 ./upload-fake-swfile.sh}"

NAME="${NAME:-TEST0000_FAKE_$(date +%m%d%Y).enc}"
TAR_GZ="${TAR_GZ:-TEST0000_FAKE_$(date +%m%d%Y)-0001.tar.gz}"
USER_EMAIL="${USER_EMAIL:-keylan.shannon@dish.com}"
RELEASE_TAG="${RELEASE_TAG:-FAKE1}"
DESCRIPTION="${DESCRIPTION:-fake test upload}"
HOST_ID="${HOST_ID:-TEST000HOST}"
KEY_NAME="${KEY_NAME:-FAKEKEY==}"

# --- Build a fake file ------------------------------------------------------
TMP_FILE="$(mktemp -t fake-swfile.XXXXXX)"
trap 'rm -f "${TMP_FILE}"' EXIT
printf 'FAKE SOFTWARE PAYLOAD %s\n' "$(date +%s)" > "${TMP_FILE}"

# base64 (no line wraps) and md5, portable across macOS/Linux
B64="$(base64 < "${TMP_FILE}" | tr -d '\n')"
if command -v md5 >/dev/null 2>&1; then
  MD5="$(md5 -q "${TMP_FILE}")"      # macOS
else
  MD5="$(md5sum "${TMP_FILE}" | awk '{print $1}')"  # Linux
fi

TIMESTAMP="$(date +%s)000"

# --- Send -------------------------------------------------------------------
curl -i -X POST \
  -H "Content-Type: application/json" \
  -H "Gnat-Authorization-Key: ${GNAT_KEY}" \
  -d "{
    \"file\": \"${B64}\",
    \"keys\": {\"${KEY_NAME}\": \"${HOST_ID}\"},
    \"name\": \"${NAME}\",
    \"description\": \"${DESCRIPTION}\",
    \"user\": \"${USER_EMAIL}\",
    \"timestamp\": ${TIMESTAMP},
    \"md5\": \"${MD5}\",
    \"tar_gz_filename\": \"${TAR_GZ}\",
    \"release_tag\": \"${RELEASE_TAG}\"
  }" \
  "${ENDPOINT}"
