#!/bin/bash
#
# Uploads an ATV software bundle to software-rollout-core via the NEW streamed endpoint:
#   POST /swrollout/v1/swfile/atv/upload   (multipart/form-data, NOT base64/JSON)
#
# The outer tar.gz is sent as-is with curl -F "file=@...". The server streams it,
# splits the inner app/sys .tgz.signed archives, and records each in sw_files.
# The inner check MD5s must be supplied here (the server does NOT compute them).
#
# Usage:
#   ./upload_atv.sh                       # uses FILE below (in DIR)
#   ./upload_atv.sh <file.tar.gz>         # a name in DIR, or an absolute/relative path
#
set -euo pipefail

# ---- Edit these -------------------------------------------------------------
BASE_URL="https://dgh-alb.dishanywhere.com:452/swrollout"   # scheme://host:port + context path
AUTH_KEY="lMgPdeUttKvUWbkWCXobnjC8urtu9V3Q9cy63z5dgAfdOlHiAJjmn5VvqpZR8pXoOFpn7j0ycZoGVOK15VBhVg"
UPLOADED_BY="Keylan.Shannon"                 # admin UI user initiating the upload
DOWNLOAD_ID="2206"                           # operator-entered package download id
TYPE="user"                                  # user | debug
SELF_TARGETING="false"                       # true | false
DIR="/Users/kshannon.pc/SWFiles/atvj5/2206-archive"
FILE="ATVMJ4_2206_10232026.tar.gz"           # default bundle if none passed

# Inner check MD5s (required by the endpoint; one per inner type present).
# NOTE: these are the MD5s of the inner .tgz.signed entries in the bundle.
CHECK_MD5_APP="63331b61e6b5ef67c28bb4ec5a162fdb"   # android_sft_app_atvmj4_p55317_user.tgz.signed
CHECK_MD5_SYS="886435de8dc182adae0edee8820ac84c"   # android_sft_sys_atvmj4_p553_user.tgz.signed
# -----------------------------------------------------------------------------

# ---- Resolve which tar file to use ------------------------------------------
SEL="${1:-$FILE}"
if [[ "$SEL" == */* ]]; then
  TAR="$SEL"
else
  TAR="$DIR/$SEL"
fi
[ -f "$TAR" ] || { echo "Missing tar file: $TAR" >&2; exit 1; }

UPLOADED_ON=$(($(date +%s) * 1000))          # epoch millis

echo "File:        $TAR"
echo "Endpoint:    $BASE_URL/v1/swfile/atv/upload"
echo "downloadId:  $DOWNLOAD_ID   type: $TYPE   uploadedBy: $UPLOADED_BY"

# ---- Upload -----------------------------------------------------------------
# -F "file=@..." streams the file from disk (no in-memory base64). Each -F adds
# one multipart field matching a @RequestParam on the controller.
echo "Uploading (this may move >1GB, be patient)..."
curl -i -X POST "$BASE_URL/v1/swfile/atv/upload" \
  -H "Gnat-Authorization-Key: $AUTH_KEY" \
  -F "file=@${TAR};type=application/gzip" \
  -F "downloadId=${DOWNLOAD_ID}" \
  -F "selfTargeting=${SELF_TARGETING}" \
  -F "checkMd5sumApp=${CHECK_MD5_APP}" \
  -F "checkMd5sumSys=${CHECK_MD5_SYS}" \
  -F "type=${TYPE}" \
  -F "uploadedBy=${UPLOADED_BY}" \
  -F "uploadedOn=${UPLOADED_ON}" \
  --max-time 0

echo
echo "Done."
