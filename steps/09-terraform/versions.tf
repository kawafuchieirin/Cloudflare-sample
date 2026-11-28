terraform {
  required_version = ">= 1.9"

  required_providers {
    cloudflare = {
      source = "cloudflare/cloudflare"
      # v5 は OpenAPI から自動生成されており、v4 とはリソース名・スキーマが大きく違う。
      # 古い記事をコピーすると動かないので、必ず v5 系のドキュメントを見る。
      version = "~> 5.29"
    }
  }
}

provider "cloudflare" {
  # Global API Key ではなく、権限を絞った API トークンを使う
  api_token = var.cloudflare_api_token
}
