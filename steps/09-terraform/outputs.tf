output "worker_url" {
  description = "デプロイされた Worker の URL"
  value       = try(cloudflare_worker.app.subdomain.url, "(workers.dev サブドメイン未設定)")
}

output "kv_namespace_id" {
  description = "KV 名前空間 ID（wrangler や cf から参照するときに使う）"
  value       = cloudflare_workers_kv_namespace.app.id
}

output "d1_database_id" {
  description = "D1 データベース ID"
  value       = cloudflare_d1_database.app.id
}

output "r2_bucket_name" {
  description = "R2 バケット名"
  value       = cloudflare_r2_bucket.app.name
}

output "worker_version_id" {
  description = "今デプロイされている version ID"
  value       = cloudflare_worker_version.app.id
}
