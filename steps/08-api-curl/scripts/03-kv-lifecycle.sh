#!/usr/bin/env bash
# KV 名前空間を作り、値を書いて読んで、最後に片付けるまでを REST API だけで行う。
#
# wrangler や Terraform が裏で何をしているかを、1 リクエストずつ見るのが目的。

set -euo pipefail
# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$(dirname "$0")/lib.sh"

load_env
require_jq
require_env CLOUDFLARE_API_TOKEN
require_env CLOUDFLARE_ACCOUNT_ID

readonly KV_BASE="/accounts/${CLOUDFLARE_ACCOUNT_ID}/storage/kv/namespaces"
TITLE="handson-api-$(date +%Y%m%d-%H%M%S)"
readonly TITLE
readonly KEY="greeting"

namespace_id=""

# 途中で失敗しても作りかけの名前空間を残さない（無料枠を無駄に食わないため）
cleanup() {
  if [[ -n "${namespace_id}" ]]; then
    section "片付け: 名前空間を削除 (DELETE ${KV_BASE}/${namespace_id})"
    cf_api DELETE "${KV_BASE}/${namespace_id}" >/dev/null \
      && echo "  削除しました: ${namespace_id}" \
      || echo "  削除に失敗しました。ダッシュボードから手動で消してください: ${namespace_id}" >&2
  fi
}
trap cleanup EXIT

section "1. 名前空間を作成 (POST ${KV_BASE})"
namespace_id="$(
  cf_api POST "${KV_BASE}" \
    -H 'content-type: application/json' \
    --data-binary "$(jq -nc --arg t "${TITLE}" '{title: $t}')" \
  | jq -r '.id'
)"
echo "  作成しました: ${namespace_id} (${TITLE})"

section "2. 値を書き込み (PUT ${KV_BASE}/<id>/values/${KEY})"
# 値は application/octet-stream のボディとして送る
cf_api PUT "${KV_BASE}/${namespace_id}/values/${KEY}" \
  -H 'content-type: application/octet-stream' \
  --data-binary 'こんにちは、REST API から書き込みました' >/dev/null
echo "  書き込みました: ${KEY}"

section "3. 値を読み出し (GET ${KV_BASE}/<id>/values/${KEY})"
# 値の取得だけは JSON ではなく生のボディが返るので cf_api を使わない
curl -sS --max-time 30 --fail-with-body \
  -H "Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
  "${CF_API_BASE}${KV_BASE}/${namespace_id}/values/${KEY}"
echo ""

section "4. キー一覧 (GET ${KV_BASE}/<id>/keys)"
cf_api GET "${KV_BASE}/${namespace_id}/keys" | jq -r '.[] | "  \(.name)"'

section "5. 名前空間一覧で確認 (GET ${KV_BASE})"
cf_api GET "${KV_BASE}" | jq -r --arg id "${namespace_id}" \
  '.[] | select(.id == $id) | "  \(.id)  \(.title)"'

# cleanup は trap で自動実行される
