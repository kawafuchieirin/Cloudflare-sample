/**
 * Step 9 の Worker。
 *
 * KV / D1 / R2 の 3 つのバインディングを Terraform から受け取って使う。
 * バンドル不要の単一ファイルにしてあるので、Terraform が
 * `content_file` でそのままアップロードできる。
 *
 * 注意: このファイルを変更して `terraform apply` すると、
 * 新しい cloudflare_worker_version が作られて差し替わる。
 */

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    try {
      switch (url.pathname) {
        case "/":
          return json({
            project: env.PROJECT_PREFIX,
            message: "Terraform で作られた Worker です",
            endpoints: ["/kv", "/d1", "/r2", "/bindings"],
          });

        case "/bindings":
          // どのバインディングが実際に注入されているかを確認する
          return json({
            KV: typeof env.KV?.get === "function",
            DB: typeof env.DB?.prepare === "function",
            BUCKET: typeof env.BUCKET?.put === "function",
            PROJECT_PREFIX: env.PROJECT_PREFIX,
          });

        case "/kv":
          return await handleKv(env);

        case "/d1":
          return await handleD1(env);

        case "/r2":
          return await handleR2(env);

        default:
          return json({ error: "Not Found", path: url.pathname }, 404);
      }
    } catch (cause) {
      // 原因を潰さずに、何が失敗したか分かる形で返す
      console.error("request failed", cause);
      return json({ error: "リクエストの処理に失敗しました", detail: String(cause) }, 500);
    }
  },
};

/** KV: 書いて読む。KV の書き込みは Free で 1,000回/日なので注意 */
async function handleKv(env) {
  const key = "last-access";
  const previous = await env.KV.get(key);
  const now = new Date().toISOString();
  await env.KV.put(key, now);

  return json({ binding: "KV", key, previous, current: now });
}

/** D1: テーブルを作って 1 行入れて数える */
async function handleD1(env) {
  await env.DB.prepare(
    `CREATE TABLE IF NOT EXISTS visits (
       id INTEGER PRIMARY KEY AUTOINCREMENT,
       visited_at TEXT NOT NULL
     )`,
  ).run();

  await env.DB.prepare("INSERT INTO visits (visited_at) VALUES (?)")
    .bind(new Date().toISOString())
    .run();

  const { results } = await env.DB.prepare("SELECT COUNT(*) AS count FROM visits").all();

  return json({ binding: "DB", totalVisits: results[0].count });
}

/** R2: オブジェクトを置いて読み戻す */
async function handleR2(env) {
  const key = "hello.txt";
  await env.BUCKET.put(key, `Terraform で作った R2 バケットです (${new Date().toISOString()})`);

  const object = await env.BUCKET.get(key);
  if (object === null) {
    return json({ error: "書き込んだはずのオブジェクトが読めませんでした", key }, 500);
  }

  return json({ binding: "BUCKET", key, size: object.size, body: await object.text() });
}

function json(data, status = 200) {
  return new Response(JSON.stringify(data, null, 2), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });
}
