# Cloudflare ハンズオン

Cloudflare の開発者向けプラットフォームを、**無料枠の範囲で手を動かして**学ぶための
段階式ハンズオン。各 Step は独立して動かせる小さなプロジェクト。

## カリキュラム

### 開発プラットフォーム編

| Step | テーマ | 学ぶこと | 状態 |
| --- | --- | --- | --- |
| [01](steps/01-hello-worker/) | **Workers** | `fetch` ハンドラ、環境変数、`ctx.waitUntil`、デプロイ | ✅ 用意済み |
| 02 | **Workers KV** | エッジ KV ストアでアクセスカウンター・短縮URL | ⬜ 未着手 |
| 03 | **D1** | SQLite ベースの SQL DB でタスク管理 API + マイグレーション | ⬜ 未着手 |
| 04 | **R2** | S3 互換オブジェクトストレージへアップロード／配信 | ⬜ 未着手 |
| 05 | **Static Assets** | 静的サイト + API を 1 つの Worker で配信（旧 Pages 相当） | ⬜ 未着手 |
| 06 | **Workers AI** | エッジで LLM 推論（`@cf/meta/llama-*` など） | ⬜ 未着手 |
| 07 | **Durable Objects + Cron** | 強整合な状態管理と定期実行 | ⬜ 未着手 |

### CLI / API / IaC 編

| Step | テーマ | 学ぶこと | 状態 |
| --- | --- | --- | --- |
| [docs/cli.md](docs/cli.md) | **CLI** | wrangler と新 CLI `cf` の違い・移行の落とし穴・コマンド対応表 | ✅ 用意済み |
| [08](steps/08-api-curl/) | **REST API** | curl + jq で API を直接叩く。`success:false` 問題とエラー処理 | ✅ 用意済み |
| [09](steps/09-terraform/) | **Terraform / IaC** | KV・D1・R2 を作り、ID をハードコードせず Worker にバインド | ✅ 用意済み |

Step 1 から順にやるのがおすすめ。CLI / API / IaC 編は Step 1 を終えた後なら
どこから入っても読める。各 Step の README に手順・つまずきポイント・次への
リンクが書いてある。

## セットアップ

```bash
# ランタイムを揃える（node 22 / pnpm 9 / terraform 1.17）
mise install

# 依存をインストール（wrangler と cf の両方が入る）
pnpm install

# Cloudflare アカウントと紐付ける（ブラウザが開く）
pnpm wrangler:login
pnpm wrangler:whoami   # 紐付けを確認
```

**CLI は wrangler と `cf` の 2 本立て**で、資格情報は共有されない。
`cf` を使うなら別途ログインする：

```bash
pnpm cf:login
pnpm cf:whoami
```

詳しい使い分けは [docs/cli.md](docs/cli.md) に書いた。

アカウントが無ければ https://dash.cloudflare.com/sign-up から無料で作れる。
**クレジットカードの登録は不要**で、Free プランのまま進められる。

> **ローカルだけなら login も不要。**
> `wrangler dev` は手元の `workerd`（Workers と同じランタイム）で動くので、
> KV / D1 / R2 もローカルエミュレーションで試せる。
> 「本番にデプロイする」「本物のクラウド側リソースを使う」ときだけアカウントが必要。
>
> さらに、アカウントを作る前に雰囲気だけ掴みたいなら
> `pnpm exec wrangler deploy --temporary` で一時的なプレビューアカウントにデプロイできる
> （URL は数日で失効する）。

## ディレクトリ構成

```
.
├── .mise.toml              # node / pnpm / terraform のバージョン固定
├── pnpm-workspace.yaml     # steps/* をワークスペースとして扱う
├── docs/
│   ├── free-tier.md        # 無料枠の上限とコスト事故の防ぎ方
│   └── cli.md              # wrangler と cf の使い分け
└── steps/
    ├── 01-hello-worker/    # Step ごとに独立したプロジェクト
    ├── 08-api-curl/        # curl + jq で REST API
    └── 09-terraform/       # Terraform で IaC
```

## 無料枠について

主要な上限は [docs/free-tier.md](docs/free-tier.md) にまとめた。
**どれも「超えたら課金」ではなく「超えたらエラーになって止まる」**のが Free プランの挙動で、
意図せず請求が発生することはない。

## よく使うコマンド

各 Step のディレクトリで実行する。

| コマンド | 内容 |
| --- | --- |
| `pnpm dev` | ローカルで起動（`http://localhost:8787`） |
| `pnpm deploy` | Cloudflare にデプロイ |
| `pnpm typegen` | `wrangler.jsonc` から型を再生成 |
| `pnpm typecheck` | 型チェック |

リポジトリのルートから：

| コマンド | 内容 |
| --- | --- |
| `pnpm wrangler:whoami` | wrangler のログイン中アカウントを表示 |
| `pnpm wrangler:login` / `pnpm wrangler:logout` | wrangler のログイン／ログアウト |
| `pnpm cf:whoami` | `cf` のログイン中アカウントを表示 |
| `pnpm cf:login` | `cf` のログイン |
| `pnpm cf:search "<やりたいこと>"` | `cf` の 2,900 コマンドを自然文で検索（認証不要） |
