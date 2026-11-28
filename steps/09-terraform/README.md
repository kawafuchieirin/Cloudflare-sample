# Step 9: Terraform で Cloudflare を IaC 化する

KV・D1・R2 を Terraform で作り、その ID をバインディングに流し込んだ Worker を
Terraform からデプロイする。**ID をどこにもハードコードしない**のがこのステップの主題。

## このステップで学ぶこと

- Cloudflare Terraform Provider **v5** のリソース構成（v4 とは別物）
- `cloudflare_worker` / `cloudflare_worker_version` / `cloudflare_workers_deployment` の役割分担
- wrangler の `kv_namespaces` などが、Terraform では `type` 付きの **単一 `bindings` 配列**になること
- API トークンを「最小権限」で作る方法
- Terraform と wrangler の**担当範囲の切り分け**

## リソース構成

```
cloudflare_workers_kv_namespace.app ─┐
cloudflare_d1_database.app ──────────┼─→ cloudflare_worker_version.app.bindings
cloudflare_r2_bucket.app ────────────┘           │
                                                 ↓
cloudflare_worker.app  ←──────────── cloudflare_workers_deployment.app
   （入れ物: 名前・観測設定）              （どの版に 100% 流すか）
```

Cloudflare はこの 3 分割を推奨している。`cloudflare_workers_script`（旧来の単一リソース）も
まだ使えるが、版とデプロイを分けられないので段階リリースができない。

## 準備: API トークンを作る

[API トークン作成ページ](https://dash.cloudflare.com/profile/api-tokens) →
「カスタムトークンを作成」で、**必要な権限だけ**を付ける。

| 種別 | 権限 | 用途 |
| --- | --- | --- |
| アカウント | Workers Scripts : Edit | Worker・version・deployment |
| アカウント | Workers KV Storage : Edit | KV 名前空間 |
| アカウント | D1 : Edit | D1 データベース |
| アカウント | Workers R2 Storage : Edit | R2 バケット |

> **Global API Key は使わない。** アカウント全権を持つため、漏れたときの被害が
> トークンと比べて桁違いに大きい。Cloudflare 自身も非推奨にしており、
> `cf` CLI は Global API Key をサポートしていない。

## 動かす

```bash
cd steps/09-terraform

# アカウント ID を調べる
cf accounts list | jq -r '.[].id'      # もしくはダッシュボード URL から

cp terraform.tfvars.example terraform.tfvars
# terraform.tfvars の account_id を自分のものに書き換える

# トークンは tfvars に書かず環境変数で渡す（履歴やファイルに残しにくい）
export TF_VAR_cloudflare_api_token='（作成したトークン）'

terraform init
terraform plan      # 何が作られるか必ず先に読む
terraform apply
```

`apply` が終わると URL が出力される：

```bash
curl "$(terraform output -raw worker_url)/bindings"   # 3 つのバインディングが true になる
curl "$(terraform output -raw worker_url)/kv"
curl "$(terraform output -raw worker_url)/d1"
curl "$(terraform output -raw worker_url)/r2"
```

## 片付け（重要）

無料枠を食いっぱなしにしないため、試し終わったら必ず消す：

```bash
terraform destroy
```

> **D1 と R2 の中身も消える。** `terraform destroy` は確認を求めてくるので、
> 消える対象の一覧を読んでから `yes` と答えること。

## Terraform と wrangler の切り分け

実務では**全部を Terraform に寄せない**のが定石。

| やること | 向いているツール | 理由 |
| --- | --- | --- |
| KV・D1・R2・トークンなどの**リソース作成** | Terraform | 一度作れば変わらない。差分管理とレビューが効く |
| Worker コードの**日常的なデプロイ** | wrangler / `cf` | 1日に何度も回る。state のロック待ちが邪魔になる |
| 本番の**段階リリース** | Terraform or `cf` | `workers_deployment` の percentage で制御 |
| ローカル開発 | wrangler / `cf` | Terraform は開発ループに関与しない |

このステップでは学習目的で Worker コードまで Terraform に載せているが、
実務では「Terraform がリソースを作り、ID を output し、wrangler がそれを使ってデプロイ」
という形が多い。

```bash
# Terraform が作った ID を wrangler 側の設定に流す例
terraform output -raw kv_namespace_id
terraform output -raw d1_database_id
```

## バンドルが必要な Worker を Terraform でデプロイする

`worker/index.mjs` は依存 import の無い単一ファイルなので、Terraform が
`content_file` でそのまま送れる。npm パッケージを使う Worker はバンドルが必要：

```bash
# wrangler でバンドルだけ行い、成果物を Terraform に渡す
wrangler deploy --dry-run --outdir build
```

このとき `wrangler.jsonc` の `compatibility_date` や `compatibility_flags` を
**Terraform 側にも同じ値でコピーする**必要がある。設定が二重管理になるので、
バンドルが必要なら素直に wrangler でデプロイするほうが保守しやすい。

## つまずきポイント

- **v4 の記事はそのまま動かない。** v5 は OpenAPI から自動生成され、リソース名も
  スキーマも大きく変わった。検索で出てきたコードを貼る前に
  [v5 移行ガイド](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs/guides/version-5-migration)
  を確認する。
- **`terraform.tfstate` には機密が入る。** ローカル state は `.gitignore` 済み。
  チームで使うなら R2 をバックエンドにするなどリモート state にする。
- **D1 の `name` 変更は replace（= データ全消失）。** `plan` の出力に
  `# forces replacement` が出ていないか必ず確認する。
- **`project_prefix` が他のリソースと衝突するとエラーになる。** R2 バケット名は
  アカウント内で一意。

## 次へ

→ [Step 8: REST API を直接叩く](../08-api-curl/) で、Terraform や CLI の下で
何が起きているかを確認する
