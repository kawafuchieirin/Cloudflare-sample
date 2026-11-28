# ------------------------------------------------------------------
# Worker 本体。Cloudflare は次の 3 リソースに分ける設計を推奨している。
#   cloudflare_worker            … Worker という「入れ物」（名前・観測設定）
#   cloudflare_worker_version    … コードとバインディングの「版」
#   cloudflare_workers_deployment… どの版に何%のトラフィックを流すか
# ------------------------------------------------------------------

resource "cloudflare_worker" "app" {
  account_id = var.account_id
  name       = "${var.project_prefix}-worker"

  observability = {
    enabled = true
  }

  subdomain = {
    # *.workers.dev で公開する
    enabled = true
  }
}

resource "cloudflare_worker_version" "app" {
  account_id         = var.account_id
  worker_id          = cloudflare_worker.app.id
  compatibility_date = var.compatibility_date

  main_module = "index.mjs"

  modules = [{
    name         = "index.mjs"
    content_type = "application/javascript+module"
    # このファイルが変わると新しい version が作られる（content_sha256 で検知される）
    content_file = "${path.module}/worker/index.mjs"
  }]

  # wrangler.jsonc の kv_namespaces / d1_databases などの代わりに、
  # Terraform では type 付きの単一 bindings 配列で表現する。
  # ID をハードコードせず Terraform が作ったリソースを参照するのがポイント。
  bindings = [
    {
      type         = "kv_namespace"
      name         = "KV"
      namespace_id = cloudflare_workers_kv_namespace.app.id
    },
    {
      type = "d1"
      name = "DB"
      id   = cloudflare_d1_database.app.id
    },
    {
      type        = "r2_bucket"
      name        = "BUCKET"
      bucket_name = cloudflare_r2_bucket.app.name
    },
    {
      type = "plain_text"
      name = "PROJECT_PREFIX"
      text = var.project_prefix
    },
  ]

  annotations = {
    workers_message = "Terraform で作成"
  }
}

resource "cloudflare_workers_deployment" "app" {
  account_id  = var.account_id
  script_name = cloudflare_worker.app.name
  strategy    = "percentage"

  versions = [{
    version_id = cloudflare_worker_version.app.id
    percentage = 100
  }]

  # 段階リリースをしたい場合は、versions に複数の版を並べて percentage を分ける。
  # 例: 新版 10% / 旧版 90%
}
