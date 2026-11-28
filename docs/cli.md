# Cloudflare の CLI: wrangler と cf

> 調査時点: 2026-11-28 / `cf` 1.0.0-rc.6 / wrangler 4.169.0

Cloudflare の CLI は**いま 2 本立て**になっている。どちらを使うかで迷うので、
役割と移行の方針を最初に押さえる。

| | wrangler | `cf` |
| --- | --- | --- |
| 位置づけ | 従来からの Workers 用 CLI | **新しい公式 CLI**（オープンベータ） |
| カバー範囲 | Workers と一部の製品 | **公開 Cloudflare API 全体（2,900+ コマンド）** |
| 設定ファイル | `wrangler.jsonc` / `wrangler.toml` | `cloudflare.config.ts`（TypeScript） |
| 環境の切り替え | `env` ブロック + `--env` | モード + `--mode` |
| 出力 | 多くが表形式（一部 `--json`） | **ほぼ全て JSON**（stdout）、進捗は stderr |
| リソース指定 | 名前で指定できるものが多い | **API が要求する ID** で指定 |
| ログイン | `wrangler login` | `cf auth login`（**資格情報は別管理**） |
| このリポジトリ | Step 1〜7 で使用 | Step 8・9 で使用 |

Cloudflare は `cf` が wrangler を置き換える方針を公表している。オープンベータ終了後に
wrangler の最終メジャー版を出し、そこから 18 ヶ月間はメンテナンスを続ける予定。
**今すぐ全部移行する必要はない**が、新しく学ぶなら両方触っておくのが得。

## インストール

このリポジトリは両方を devDependency として固定しているので、`pnpm install` だけで入る。

```bash
pnpm exec wrangler --version   # 4.169.0
pnpm exec cf --version         # 1.0.0-rc.6
```

グローバルに入れる場合（`cf` は `cloudflare` という別名でも動く）：

```bash
pnpm add --global cf
```

## ログインは別々に必要

**`cf` は wrangler のログインを再利用しない。**

```bash
pnpm wrangler:login    # wrangler login
pnpm cf:login          # cf auth login
pnpm cf:whoami         # cf auth whoami
```

SSH 越しやコンテナ内では `cf auth login --no-browser` を使うとリンクが表示されるだけになる。

CI では両方とも同じ環境変数を読む：

```bash
export CLOUDFLARE_API_TOKEN=...
export CLOUDFLARE_ACCOUNT_ID=...
```

## コマンドの探し方（`cf` の最大の武器）

2,900 コマンドあるので暗記は無理。**自然文で検索する**のが正式な使い方。

```bash
# やりたいことを説明する。認証不要・ローカルで動く
cf cli search "create a kv namespace"

# 見つけたコマンドが叩く API の形を見る
cf schema d1 query

# 公式ドキュメントを検索する
cf docs search "durable objects free tier"
```

> **検索クエリに固有情報を入れない。** `cf` 自身が警告している通り、
> アカウント ID・ドメイン・メールアドレス・トークンなどは含めず、
> 「操作」と「リソース種別」だけを書く。

シェル補完も入れておくと楽：

```bash
cf complete zsh >> ~/.zshrc
```

## wrangler → cf のコマンド対応

| やること | wrangler | `cf` |
| --- | --- | --- |
| ログイン | `wrangler login` | `cf auth login` |
| 確認 | `wrangler whoami` | `cf auth whoami` |
| ローカル開発 | `wrangler dev` | `cf dev` ※要 migrate |
| デプロイ | `wrangler deploy` | `cf deploy` ※要 migrate |
| ログ追尾 | `wrangler tail <NAME>` | `cf observability tail --worker <NAME>` |
| シークレット登録 | `wrangler secret put KEY` | `cf workers secrets update` |
| KV 名前空間作成 | `wrangler kv namespace create <NAME>` | `cf kv namespaces create --title <NAME>` |
| D1 一覧 | `wrangler d1 list` | `cf d1 list` |
| D1 クエリ | `wrangler d1 execute <NAME> --command ...` | `cf d1 query <DATABASE_ID> --sql ...` |
| R2 バケット一覧 | `wrangler r2 bucket list` | `cf r2 buckets list` |
| 版の作成 | `wrangler versions upload` | `cf workers versions create` |
| 設定の移行 | — | `cf migrate` |

名前ではなく **ID** を要求する点が実際に一番つまずく：

```bash
wrangler d1 execute my-database --remote --command "SELECT 1"
cf d1 query <DATABASE_ID> --sql "SELECT 1"
```

`cf observability tail` は Workers Logs を使うので、対象 Worker で
Workers Logs（`observability.enabled`）を先に有効にしておく必要がある。

## ⚠️ 移行前に cf dev / cf build / cf deploy を実行しない

これが `cf` 最大の事故ポイント。公式ドキュメントも Caution を出している。

`cf dev` / `cf build` / `cf deploy` は `cloudflare.config.ts` しか読まない。
`wrangler.jsonc` のあるプロジェクトでそのまま実行すると、プロジェクトの形によって：

- フレームワーク無しの Worker → エラーで停止（まだ軽傷）
- Vite プラグイン利用 → **自分の設定を含まない `cloudflare.config.ts` が勝手に生成される**
- 静的アセット + `index.html` → **コードもバインディングも無い別物の Worker ができる**

しかも `package.json`・`.gitignore`・`vite.config.ts`・ロックファイルまで書き換わる。
CI では確認なしで実行される。

**必ず `cf migrate` を先に実行する。**

```bash
cd steps/01-hello-worker
cf migrate            # wrangler.jsonc を読んで cloudflare.config.ts を生成
```

誤って実行してしまった場合の戻し方：

```bash
git status                              # 変更・新規ファイルを確認
git restore package.json                # 変更されたファイルを戻す
rm -rf cloudflare.config.ts wrangler.config.ts .cloudflare/   # 新規ファイルを削除
cf migrate                              # cloudflare.config.ts があると migrate は動かない
```

> このリポジトリの Step 1〜7 は wrangler プロジェクトのまま置いてある。
> `cf` を試すなら、**リソース系コマンド**（`cf kv namespaces list`、`cf d1 list` など）は
> 移行せずどのディレクトリでも安全に使える。プロジェクト系コマンドだけが要注意。

## wrangler 側で覚えておくコマンド

```bash
# 開発
wrangler dev                      # ローカル（workerd）で起動
wrangler dev --remote             # クラウド側リソースに接続（無料枠を消費する）

# デプロイと版管理
wrangler deploy
wrangler deploy --dry-run --outdir build   # バンドルだけ行う（Terraform に渡すときに使う）
wrangler deploy --temporary                # ログインせず一時アカウントに出す
wrangler versions list
wrangler rollback                          # 直前の版に戻す

# 型とシークレット
wrangler types                    # wrangler.jsonc から worker-configuration.d.ts を生成
wrangler secret put API_KEY       # 本番のシークレット
# ローカルのシークレットは .dev.vars に書く（.gitignore 済み）

# 調査と片付け
wrangler tail                     # 本番のログを追尾
wrangler kv namespace list
wrangler d1 list
wrangler r2 bucket list
wrangler deployments list
wrangler delete                   # この Worker を削除
```

## テレメトリ

どちらの CLI も既定で匿名の利用統計を送る。止めるには：

```bash
export DO_NOT_TRACK=1        # 両方に効く。最優先
export CF_SEND_TELEMETRY=0   # cf 用
export WRANGLER_SEND_METRICS=false
```

**wrangler で無効化していても `cf` では別途設定が必要。**

## 出典

- [Cloudflare CLI (cf) 公式ドキュメント](https://developers.cloudflare.com/cf/)
- [cf for Wrangler users](https://developers.cloudflare.com/cf/wrangler/)
- [Wrangler to cf reference](https://developers.cloudflare.com/cf/wrangler/reference/)
- [cf 環境変数](https://developers.cloudflare.com/cf/environment-variables/)
- [Wrangler 公式ドキュメント](https://developers.cloudflare.com/workers/wrangler/)
