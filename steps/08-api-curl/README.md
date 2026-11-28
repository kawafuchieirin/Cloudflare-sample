# Step 8: Cloudflare REST API を直接叩く

wrangler・`cf`・Terraform はすべて同じ REST API のクライアント。
その API を curl で直接叩いて、ツールの下で何が起きているかを確認する。

## このステップで学ぶこと

- Cloudflare API の構造（`https://api.cloudflare.com/client/v4/...`）
- API トークンによる認証（`Authorization: Bearer ...`）
- **Cloudflare API は HTTP 200 でも `success: false` を返す**という落とし穴
- `errors[].code` を見たエラーハンドリング
- 同じ操作を curl / `cf` / Terraform でやり比べる

## 準備

```bash
cd steps/08-api-curl
cp .env.example .env
```

[API トークン作成ページ](https://dash.cloudflare.com/profile/api-tokens) で
「カスタムトークンを作成」し、**アカウント → Workers KV Storage : Edit** だけを付ける。
作ったトークンを `.env` の `CLOUDFLARE_API_TOKEN` に設定する。

> `.env` は `.gitignore` 済み。トークンはコミットしないこと。

## 動かす

```bash
./scripts/01-verify-token.sh    # トークンが有効か確認
./scripts/02-list-accounts.sh   # アカウント ID を調べて .env に設定
./scripts/03-kv-lifecycle.sh    # KV を作成 → 書込 → 読出 → 一覧 → 削除
```

`03-kv-lifecycle.sh` は `trap` で後片付けするので、**途中で失敗しても
作りかけの名前空間が残らない**。無料枠を無駄に消費しないための定石。

## スクリプトの読みどころ

| ファイル | 中身 |
| --- | --- |
| `scripts/lib.sh` | 共通処理。`cf_api` 関数がエラーハンドリングの実装例 |
| `scripts/01-verify-token.sh` | 最初に通すべき疎通確認 |
| `scripts/02-list-accounts.sh` | アカウント ID の調べ方 |
| `scripts/03-kv-lifecycle.sh` | 1 リクエストずつ KV を操作する |

## Cloudflare API のハマりどころ

### 1. HTTP ステータスだけ見ていると失敗を見逃す

Cloudflare API は処理に失敗しても HTTP 200 を返すことがあり、本当の結果は
ボディの `success` にある。レスポンスは常にこの形：

```json
{
  "success": true,
  "errors": [],
  "messages": [],
  "result": { }
}
```

`lib.sh` の `cf_api` は**両方**を検査している：

```bash
if [[ "${status}" != 2* ]] || [[ "$(jq -r '.success // false' <<<"${body}")" != "true" ]]; then
```

### 2. KV の値取得だけ JSON を返さない

`GET .../values/{key}` は値そのもの（生のバイト列）を返す。
だから `03-kv-lifecycle.sh` の手順 3 だけ `cf_api` を使わず直接 curl している。
書き込みも `application/octet-stream` のボディとして送る。

### 3. Global API Key は使わない

アカウント全権を持つので、漏れたときの被害が大きい。必ず権限を絞った
API トークンを使う。`cf` CLI は Global API Key をそもそもサポートしていない。

### 4. 外部通信なので必ず失敗を想定する

`cf_api` は `--max-time 30` でハングを防ぎ、`--retry 3 --retry-connrefused` で
一時的な失敗だけ再試行している。リトライしてよいのは冪等な操作だけなので、
`POST`（= 作成）を無条件にリトライすると二重作成になりうる点には注意。

## curl / cf / Terraform を比べる

同じ「KV 名前空間を作る」操作：

```bash
# curl: 何が起きているか全部見える。トークン・アカウント ID を自分で管理する
curl -X POST "https://api.cloudflare.com/client/v4/accounts/${ACCOUNT_ID}/storage/kv/namespaces" \
  -H "Authorization: Bearer ${TOKEN}" \
  -H 'content-type: application/json' \
  --data '{"title":"my-namespace"}'

# cf: 認証とアカウント選択を CLI が面倒を見る。出力は JSON
cf kv namespaces create --title my-namespace

# wrangler: Workers 開発に特化。設定ファイルへの追記まで案内してくれる
wrangler kv namespace create my-namespace

# Terraform: 宣言的。差分が見えて、消すのも destroy 一発
#   resource "cloudflare_workers_kv_namespace" "app" { ... }
```

| | 向いている場面 |
| --- | --- |
| curl | API の挙動を調べる・一度きりの操作・CI で軽量に叩く |
| `cf` | 対話的な調査、Cloudflare 全製品の操作 |
| wrangler | Workers のローカル開発とデプロイ |
| Terraform | 長期的に維持するリソースの管理 |

## 次へ

→ [Step 9: Terraform で IaC 化](../09-terraform/)
→ CLI の全体像は [docs/cli.md](../../docs/cli.md)
