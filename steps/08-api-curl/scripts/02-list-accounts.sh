#!/usr/bin/env bash
# アカウント ID を調べる。他のほぼ全ての API で必要になる。

set -euo pipefail
# shellcheck source-path=SCRIPTDIR source=lib.sh
source "$(dirname "$0")/lib.sh"

load_env
require_jq
require_env CLOUDFLARE_API_TOKEN

section "アクセスできるアカウント (GET /accounts)"
cf_api GET /accounts | jq -r '.[] | "  \(.id)  \(.name)"'

cat <<'EOF'

上の ID を .env の CLOUDFLARE_ACCOUNT_ID に設定してください。

参考: 同じことを cf CLI でやると 1 行です
  cf accounts list | jq -r '.[] | "\(.id)  \(.name)"'
EOF
