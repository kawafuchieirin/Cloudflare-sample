# Step 1: Workers の基本

最初の Worker をローカルで動かし、デプロイして世界中のエッジで実行する。

## このステップで学ぶこと

- Worker は「`fetch(request, env, ctx)` を export するだけ」であること
- `env` 経由で環境変数やバインディングを受け取る仕組み
- `ctx.waitUntil()` でレスポンス後の処理を走らせる方法
- Cloudflare 固有の `request.cf`（位置情報など）
- `wrangler dev`（ローカル）と `wrangler deploy`（本番）の違い

## 動かす

```bash
cd steps/01-hello-worker
pnpm dev          # → http://localhost:8787
```

別のターミナルから叩いてみる：

```bash
curl "http://localhost:8787/api/hello?name=Eirin"
curl "http://localhost:8787/api/whoami"
curl -X POST http://localhost:8787/api/echo \
  -H 'content-type: application/json' -d '{"hello":"cloudflare"}'
```

`pnpm dev` 中にターミナルで `d` を押すとブラウザの DevTools が開き、`console.log`
（`ctx.waitUntil` の中のログ）やネットワークを確認できる。

## デプロイする

```bash
pnpm deploy
```

初回は `https://01-hello-worker.<あなたのサブドメイン>.workers.dev` が払い出される。
デプロイ後に `/api/whoami` を叩くと、`colo` に実際に処理したデータセンター（例: `NRT` = 東京）が入る。
ローカルのダミー値ではなく、本物のエッジで動いている証拠になる。

アカウントをまだ作っていない場合は、一時的なプレビューアカウントで試せる：

```bash
pnpm exec wrangler deploy --temporary
```

払い出された URL は数日で失効するので、継続して使うならサインアップしてから `pnpm deploy` する。

## 読みどころ

| ファイル | 中身 |
| --- | --- |
| `src/index.ts` | Worker の本体。ルーティングを手書きして仕組みを見る |
| `wrangler.jsonc` | Worker の設定。コメント付きで各項目を説明 |
| `worker-configuration.d.ts` | `wrangler types` が自動生成する型。**手で編集しない** |

`wrangler.jsonc` を変更したら `pnpm typegen` を実行して型を再生成する。

## つまずきポイント

- **`compatibility_date` は「ランタイムの挙動を固定する日付」**。過去の日付にすると古い挙動になる。
  むやみに変えず、変えたら必ず動作確認する。
- **Free プランの CPU 時間は 1 リクエストあたり 10ms**。重い同期処理（巨大な JSON の
  パースや暗号処理のループ）を書くと `Error 1102` で落ちる。I/O の待ち時間は
  CPU 時間に含まれないので、外部 API を待つだけなら問題ない。
- **`vars` に秘密情報を書かない**。コミットされてしまう。シークレットは
  `wrangler secret put API_KEY` で登録し、ローカルでは `.dev.vars` を使う（`.gitignore` 済み）。

## 次へ

→ [Step 2: Workers KV](../02-kv-counter/) で状態を保存する
