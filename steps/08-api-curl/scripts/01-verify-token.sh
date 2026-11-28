#!/usr/bin/env bash
# トークンが有効か、どの権限を持っているかを確認する。
# API を叩き始める前にこれを通しておくと、権限不足の切り分けが楽になる。

set -euo pipefail
# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$(dirname "$0")/lib.sh"

load_env
require_jq
require_env CLOUDFLARE_API_TOKEN

section "トークンの検証 (GET /user/tokens/verify)"
cf_api GET /user/tokens/verify | jq '{status, id, expires_on}'

section "トークンに付いている権限 (GET /user/tokens/permission_groups)"
echo "※ このトークン自身の権限ではなく、設定可能な権限グループの一覧です"
cf_api GET /user/tokens/permission_groups \
  | jq -r 'map(select(.name | test("KV|D1|R2|Workers"))) | .[] | "  \(.name)"' \
  | sort -u | head -20
