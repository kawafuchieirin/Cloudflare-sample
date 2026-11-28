# 無料枠（Free プラン）の上限

> 調査時点: 2026-11-28。Cloudflare の料金・上限は変わるので、**最終的な判断は必ず
> [公式の料金ページ](https://developers.cloudflare.com/workers/platform/pricing/) と
> ダッシュボードの実使用量で確認する**こと。以下は学習用の目安。

## Free プランの最大の安心ポイント

Free プランは**上限を超えると課金されるのではなく、エラーを返して停止する**。
日次の上限は **00:00 UTC（日本時間 9:00）にリセット**される。
したがって「寝ている間に高額請求」は構造的に起きない。クレジットカードの登録も不要。

## 主要サービスの上限

| サービス | 無料枠 | 補足 |
| --- | --- | --- |
| **Workers** | 100,000 リクエスト/日、CPU 10ms/リクエスト | I/O 待ちは CPU 時間に含まれない |
| **Workers KV** | 読み取り 100,000/日、書き込み・削除・list 各 1,000/日、保存 1GB | **書き込みが 1,000/日と少ない**ので注意 |
| **D1** | 読み取り 500万行/日、書き込み 10万行/日 | DB 数・サイズにも上限あり（公式で確認） |
| **R2** | 保存 10GB、Class A 100万/月、Class B 1,000万/月 | **エグレス（転送量）は無料** |
| **Durable Objects** | 10万リクエスト/日、13,000 GB秒/日 | Free では SQLite バックエンドのみ |
| **Workers AI** | 10,000 Neurons/日 | モデルごとに Neuron 消費量が違う |
| **Static Assets** | 無制限・無料 | 静的ファイルの配信はリクエスト数にカウントされない |
| **Cron Triggers** | 利用可 | Worker 1 つあたり複数スケジュール可 |

## 学習時に気をつけること

1. **KV の書き込み 1,000/日が一番早く枯れる。**
   アクセスごとに KV へ書くカウンターを作ると、1,000 アクセスで止まる。
   カウンターのような用途は本来 Durable Objects か D1 が適任。
   Step 2 ではこの制約自体を体験する。

2. **Step 8・9 は本物のリソースを作るので無料枠を消費する。**
   REST API（Step 8）と Terraform（Step 9）はローカルエミュレーションが無い。
   Step 8 のスクリプトは `trap` で後片付けし、Step 9 は `terraform destroy` で消せるので、
   **試したら必ず片付ける**。

3. **`wrangler dev` はローカル実行なので無料枠を消費しない。**
   練習は基本ローカルで回し、仕上げだけデプロイするのが安全かつ速い。
   クラウド側のリソースに繋ぐ場合は `wrangler dev --remote` を使うが、
   こちらは無料枠を消費する。

4. **使い終わったリソースは消す。**
   R2 バケットに大きなファイルを置いたままにすると保存容量を食う。
   ```bash
   # wrangler で確認・削除
   pnpm exec wrangler kv namespace list
   pnpm exec wrangler d1 list
   pnpm exec wrangler r2 bucket list
   pnpm exec wrangler deployments list     # 各 Step のディレクトリで
   pnpm exec wrangler delete               # その Worker を削除

   # cf でも同じことができる（出力は JSON）
   pnpm exec cf kv namespaces list
   pnpm exec cf d1 list
   pnpm exec cf r2 buckets list

   # Terraform で作ったものは Terraform で消す
   cd steps/09-terraform && terraform destroy
   ```

5. **ダッシュボードで実使用量を見る癖をつける。**
   Workers & Pages → 対象の Worker → Metrics。
   `wrangler.jsonc` で `observability.enabled: true` にしてあればログも見られる。

## 出典

- [Pricing · Cloudflare Workers docs](https://developers.cloudflare.com/workers/platform/pricing/)（公式・最優先）
- [Cloudflare Workers Free Plan Limits (2026)](https://www.cloudhim.com/cloudflare/cloudflare-workers-free-plan-limits)
- [Cloudflare D1, KV and Workers Limits](https://fabricate.build/blog/cloudflare-d1-kv-workers-limits)
- [Which Cloudflare Services Are Free? 2025 Free Tier Guide](https://dev.to/ioniacob/which-cloudflare-services-are-free-2025-free-tier-guide-53jl)
