# ------------------------------------------------------------------
# ストレージ系リソース。いずれもゾーン（ドメイン）不要でアカウント単位に作れる。
# ------------------------------------------------------------------

resource "cloudflare_workers_kv_namespace" "app" {
  account_id = var.account_id
  title      = "${var.project_prefix}-kv"
}

resource "cloudflare_d1_database" "app" {
  account_id = var.account_id
  name       = "${var.project_prefix}-db"

  # D1 を作り直すとデータは失われる。name の変更は replace を引き起こすので注意。
}

resource "cloudflare_r2_bucket" "app" {
  account_id = var.account_id
  name       = "${var.project_prefix}-bucket"

  # location は best-effort かつ「同名バケットの初回作成時のみ」反映される
  location      = "apac"
  storage_class = "Standard"
}
