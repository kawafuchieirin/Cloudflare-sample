variable "cloudflare_api_token" {
  description = "権限を絞った Cloudflare API トークン。tfvars には書かず環境変数 TF_VAR_cloudflare_api_token で渡す"
  type        = string
  sensitive   = true
}

variable "account_id" {
  description = "Cloudflare アカウント ID（`cf accounts list` で確認できる）"
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{32}$", var.account_id))
    error_message = "account_id は 32 桁の16進文字列です。ダッシュボード URL か `cf accounts list` で確認してください。"
  }
}

variable "project_prefix" {
  description = "作成するリソース名の接頭辞。他のリソースと衝突しない名前にする"
  type        = string
  default     = "handson-tf"

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{1,30}$", var.project_prefix))
    error_message = "project_prefix は英小文字・数字・ハイフンのみで 2〜31 文字にしてください。"
  }
}

variable "compatibility_date" {
  description = "Workers ランタイムの互換性日付"
  type        = string
  default     = "2026-11-01"
}
