#!/usr/bin/env bash
# Tells IndexNow (Bing, Yandex and other participating search engines) that the
# pages in the live sitemap have changed. Run it after a push has deployed.
#   bash scripts/indexnow.sh
set -euo pipefail

HOST="redcall.com.au"
KEY="e7d98cb179c669e67809ced8ddd86de7"
KEY_LOCATION="https://${HOST}/${KEY}.txt"
SITEMAP="https://${HOST}/sitemap.xml"

# The key file must be live first, or the submission is rejected.
if [ "$(curl -s "${KEY_LOCATION}")" != "${KEY}" ]; then
  echo "The key file is not live at ${KEY_LOCATION} yet. Push and wait for the deploy, then try again." >&2
  exit 1
fi

# Every <loc> in the live sitemap, as a JSON list.
URLS=$(curl -s "${SITEMAP}" | grep -o '<loc>[^<]*</loc>' | sed -e 's#<loc>##' -e 's#</loc>##')
if [ -z "${URLS}" ]; then
  echo "No URLs found in ${SITEMAP}." >&2
  exit 1
fi
URL_LIST=$(printf '%s\n' "${URLS}" | sed 's/.*/"&"/' | paste -sd, -)

echo "Submitting $(printf '%s\n' "${URLS}" | wc -l | tr -d ' ') URLs to IndexNow..."
STATUS=$(curl -s -o /dev/null -w '%{http_code}' -X POST "https://api.indexnow.org/indexnow" \
  -H "Content-Type: application/json; charset=utf-8" \
  -d "{\"host\":\"${HOST}\",\"key\":\"${KEY}\",\"keyLocation\":\"${KEY_LOCATION}\",\"urlList\":[${URL_LIST}]}")

case "${STATUS}" in
  200|202) echo "Done (HTTP ${STATUS}). Search engines will pick up the changes." ;;
  *) echo "IndexNow replied HTTP ${STATUS}. 403 means the key file wasn't found; 422 means a URL doesn't match the host." >&2; exit 1 ;;
esac
