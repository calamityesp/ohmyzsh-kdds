#!/bin/bash
#
# Uploads a software rollout tar.gz to software-rollout-core via POST /swrollout/v1/swfile/upload.
# The endpoint expects the file as a base64 string inside a JSON body (byte[] field, Jackson-decoded).
#
# Usage:
#   ./upload.sh                         # uses FILE_NAME below (in DIR)
#   ./upload.sh <file.tar.gz>           # a filename in DIR, or an absolute/relative path
#   ./upload.sh /abs/path/to/file.tar.gz
#
# Everything (base64, md5, JSON name, tar_gz_filename, payload) is derived from the
# selected tar file. The filename MUST match [client]_[softver]_[MMddyyyy].ext[.ext],
# e.g. ATVJ5S_2206_10232026.tar.gz
#
set -euo pipefail

# ---- Edit these -------------------------------------------------------------
BASE_URL="https://dgh-alb.dishanywhere.com:452/swrollout"   # scheme://host:port + context path
AUTH_KEY="lMgPdeUttKvUWbkWCXobnjC8urtu9V3Q9cy63z5dgAfdOlHiAJjmn5VvqpZR8pXoOFpn7j0ycZoGVOK15VBhVg"
USER_NAME="Keylan.Shannon"                   # uploader
KEY_STR="FAKEKEY=="                          # keys map: keyStr -> host (one DB row + presign per entry)
HOST_ID="ATVJ5"                              # valid hosts: ATVJ5 / ATVJ5S
RELEASE_TAG="2206"
DIR="/Users/kshannon.pc/SWFiles/atvj5/2206"  # default directory for files given by name
FILE_NAME="ATVJ5S_2206_10232026.tar.gz"      # default file if none passed on the command line
# -----------------------------------------------------------------------------

# ---- Resolve which tar file to use ------------------------------------------
# Priority: command-line arg > FILE_NAME default. A bare name is looked up in DIR;
# a path with a slash is used as given.
SEL="${1:-$FILE_NAME}"
if [[ "$SEL" == */* ]]; then
  TAR="$SEL"
else
  TAR="$DIR/$SEL"
fi
[ -f "$TAR" ] || { echo "Missing tar file: $TAR" >&2; exit 1; }

# ---- Derive everything from the selected file -------------------------------
BASENAME="$(basename "$TAR")"                 # e.g. ATVJ5S_2206_10232026.tar.gz
NAME="$BASENAME"                              # JSON "name" sent to the server (must match regex)
B64="${TAR}.b64"                              # base64 sidecar next to the tar
PAYLOAD="${TAR}.payload.json"                 # per-file payload (no cross-file clobber)

# Split client_softver_date from the name for tar_gz_filename.
CLIENT="$(echo "$BASENAME" | cut -d'_' -f1)"
SOFTVER="$(echo "$BASENAME" | cut -d'_' -f2)"
DATE_PART="$(echo "$BASENAME" | cut -d'_' -f3 | cut -c1-8)"
TAR_GZ_FILENAME="${CLIENT}_HOST0001_${SOFTVER}_${DATE_PART}-0001.tar.gz"

echo "File:        $TAR"
echo "name:        $NAME"
echo "tar_gz_name: $TAR_GZ_FILENAME"

# ---- Generate base64 (only if missing or older than the tar) ----------------
if [ ! -f "$B64" ] || [ "$TAR" -nt "$B64" ]; then
  echo "Generating base64 -> $B64 ..."
  base64 -i "$TAR" -o "$B64"      # macOS base64; no line wrapping by default
else
  echo "Reusing existing base64: $B64"
fi

# ---- Build payload.json (reuse only if complete) ----------------------------
# A complete payload is larger than the b64 source AND ends with the metadata.
# An interrupted build leaves a truncated stub with no "name" field, which the
# server rejects with a filename-format 500.
if [ -f "$PAYLOAD" ] \
   && [ "$(stat -f%z "$PAYLOAD")" -gt "$(stat -f%z "$B64")" ] \
   && tail -c 200 "$PAYLOAD" | grep -q '"name":'; then
  echo "Complete payload already exists; skipping rebuild: $PAYLOAD"
else
  [ -f "$PAYLOAD" ] && { echo "Existing payload looks incomplete; rebuilding."; rm -f "$PAYLOAD"; }
  echo "Computing md5..."
  MD5=$(md5 -q "$TAR")
  TS=$(($(date +%s) * 1000))

  echo "Building payload..."
  {
    printf '{"file":"'
    tr -d '\n\r' < "$B64"
    printf '","name":"%s","keys":{"%s":"%s"},"user":"%s","timestamp":%s,"md5":"%s","tar_gz_filename":"%s","release_tag":"%s"}' \
      "$NAME" "$KEY_STR" "$HOST_ID" "$USER_NAME" "$TS" "$MD5" "$TAR_GZ_FILENAME" "$RELEASE_TAG"
  } > "$PAYLOAD"
fi

# ---- Upload -----------------------------------------------------------------
echo "Uploading (this may move >1GB, be patient)..."
# -T streams the file from disk instead of buffering it in memory (avoids curl OOM).
# -T defaults to PUT, so -X POST forces the correct method for this endpoint.
curl -i -X POST "$BASE_URL/v1/swfile/upload" \
  -H "Content-Type: application/json" \
  -H "Gnat-Authorization-Key: $AUTH_KEY" \
  -T "$PAYLOAD" \
  --max-time 0

echo
echo "Done. Artifacts for this run: $B64  and  $PAYLOAD (delete when finished)."
