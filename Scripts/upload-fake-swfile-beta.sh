#!/usr/bin/env bash
# Upload a fake software file. Edit the variables below, then run: ./upload-fake-swfile.sh
#
# Filename MUST be: [client]_[host]_[softver]_[MMddyyyy].[ext]
#   - 4 parts split by "_", all alphanumeric except the date
#   - date is 8 digits MMddyyyy, between ~2016 and ~2030
#   - extension is 3-6 letters

GNAT_KEY="oAyS55C60u55uMfzxGorLrIFOrMOHAvRd9oEwtm0CCGK9eVMBcKqkUr5ti7sI27pllJYDbIxp7eLNH1UQNSvr1YWfMSY9cFyAifxYXDwOrgB6PBBWgNA2qfT8iIPHIcpg0X2y9CvYEN5ZQATnymyMyEJaCqVlPIOHMv6tyjEXY"
URL="https://bgh-swrollout-bulk-soak.dishanywhere.com:443/swrollout/v1/swfile/upload"

NAME="TEST0003_FAKE_03252026.enc"
TAR_GZ="TEST0001_HOST0001_SW1_03252026-0001.tar.gz"

B64="RkFLRSBTT0ZUV0FSRQo="          # base64 of "FAKE SOFTWARE"
MD5="d41d8cd98f00b204e9800998ecf8427e"

curl -i -X POST \
  -H "Content-Type: application/json" \
  -H "Gnat-Authorization-Key: ${GNAT_KEY}" \
  -d "{
    \"file\": \"${B64}\",
    \"keys\": {\"FAKEKEY==\": \"TEST000HOST\"},
    \"name\": \"${NAME}\",
    \"description\": \"fake test upload\",
    \"user\": \"keylan.shannon@dish.com\",
    \"timestamp\": $(date +%s000),
    \"md5\": \"${MD5}\",
    \"tar_gz_filename\": \"${TAR_GZ}\",
    \"release_tag\": \"FAKE1\"
  }" \
  "${URL}"
