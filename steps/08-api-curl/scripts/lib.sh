#!/usr/bin/env bash
# Cloudflare REST API を叩くための共通処理。各スクリプトから source する。

set -euo pipefail

readonly CF_API_BASE="https://api.cloudflare.com/client/v4"

# .env を読み込む（スクリプトの位置から見た親ディレクトリ）
load_env() {
  local step_dir
  step_dir="$(cd "$(dirname "${BASH_SOURCE[1]}")/.." && pwd)"

  if [[ -f "${step_dir}/.env" ]]; then
    set -o allexport
    # shellcheck disable=SC1091
    source "${step_dir}/.env"
    set +o allexport
  fi
}

# 必須の環境変数が無ければ、何をすべきか示して止める
require_env() {
  local name="$1"
  if [[ -z "${!name:-}" ]]; then
    cat >&2 <<EOF
エラー: 環境変数 ${name} が設定されていません。

  cd $(cd "$(dirname "${BASH_SOURCE[1]}")/.." && pwd)
  cp .env.example .env
  # .env を編集して ${name} を設定する

EOF
    return 1
  fi
}

# jq が無いと以降の整形ができないので先に確認する
require_jq() {
  if ! command -v jq >/dev/null 2>&1; then
    echo "エラー: jq が必要です。'brew install jq' などで入れてください。" >&2
    return 1
  fi
}

# Cloudflare API を呼び、成功レスポンスの result 部分だけを標準出力に出す。
#
# 使い方: cf_api GET /accounts
#         cf_api POST /accounts/xxx/storage/kv/namespaces --json '{"title":"foo"}'
#
# 失敗時は errors を読める形で標準エラーに出し、非ゼロで終了する（握りつぶさない）。
cf_api() {
  local method="$1" path="$2"
  shift 2

  local raw status body
  # --max-time でハングを防ぎ、--retry で一時的な失敗だけ再試行する
  if ! raw="$(curl -sS \
        --max-time 30 \
        --retry 3 --retry-delay 1 --retry-connrefused \
        -w $'\n%{http_code}' \
        -X "${method}" \
        -H "Authorization: Bearer ${CLOUDFLARE_API_TOKEN}" \
        "$@" \
        "${CF_API_BASE}${path}")"; then
    echo "エラー: ${method} ${path} への通信に失敗しました。" >&2
    return 1
  fi

  status="$(printf '%s' "${raw}" | tail -n 1)"
  body="$(printf '%s' "${raw}" | sed '$d')"

  # Cloudflare API は HTTP 200 でも success:false を返すことがあるので両方見る
  if [[ "${status}" != 2* ]] || [[ "$(jq -r '.success // false' <<<"${body}" 2>/dev/null)" != "true" ]]; then
    {
      echo "エラー: ${method} ${path} が失敗しました (HTTP ${status})"
      jq -r '.errors[]? | "  [\(.code)] \(.message)"' <<<"${body}" 2>/dev/null \
        || printf '  %s\n' "${body}"
    } >&2
    return 1
  fi

  jq '.result' <<<"${body}"
}

# 見出しを出す
section() {
  printf '\n\033[1m=== %s ===\033[0m\n' "$1"
}
