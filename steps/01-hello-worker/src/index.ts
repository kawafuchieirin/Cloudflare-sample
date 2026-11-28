/**
 * Step 1: Workers の基本
 *
 * Worker は「リクエストを受けて Response を返す関数」を default export するだけ。
 * サーバーを listen したりポートを開いたりはしない。
 */

export default {
  /**
   * @param request 受信した HTTP リクエスト（Web 標準の Request）
   * @param env     wrangler.jsonc の vars やバインディング（KV/D1/R2 など）が入る
   * @param ctx     実行コンテキスト。レスポンス後の非同期処理などに使う
   */
  async fetch(request: Request, env: Env, ctx: ExecutionContext): Promise<Response> {
    const url = new URL(request.url);

    // レスポンスを返した「後」に走る処理。ログ送信などに使う。
    // これを使わずに await を忘れると処理が打ち切られる点が Workers 特有。
    ctx.waitUntil(logAccess(url.pathname));

    switch (url.pathname) {
      case "/":
        return handleIndex(env);

      case "/api/hello":
        return handleHello(url, env);

      case "/api/whoami":
        return handleWhoami(request);

      case "/api/echo":
        return handleEcho(request);

      default:
        return json({ error: "Not Found", path: url.pathname }, 404);
    }
  },
} satisfies ExportedHandler<Env>;

/** トップページ: 動作確認用の HTML を返す */
function handleIndex(env: Env): Response {
  const html = `<!doctype html>
<html lang="ja">
  <head>
    <meta charset="utf-8" />
    <title>Step 1 - Hello Worker</title>
    <style>
      body { font-family: system-ui, sans-serif; max-width: 40rem; margin: 3rem auto; padding: 0 1rem; line-height: 1.7; }
      code { background: #f3f3f3; padding: 0.1em 0.4em; border-radius: 4px; }
    </style>
  </head>
  <body>
    <h1>${env.GREETING}, Cloudflare Workers 👋</h1>
    <p>環境: <code>${env.ENVIRONMENT}</code></p>
    <ul>
      <li><a href="/api/hello?name=Eirin">/api/hello?name=Eirin</a> — クエリパラメータと環境変数</li>
      <li><a href="/api/whoami">/api/whoami</a> — リクエスト元の情報（エッジの位置情報）</li>
      <li><code>POST /api/echo</code> — リクエストボディのエコー</li>
    </ul>
  </body>
</html>`;

  return new Response(html, {
    headers: { "content-type": "text/html; charset=utf-8" },
  });
}

/** クエリパラメータと環境変数を使う例 */
function handleHello(url: URL, env: Env): Response {
  const name = url.searchParams.get("name") ?? "world";
  return json({
    message: `${env.GREETING}, ${name}!`,
    environment: env.ENVIRONMENT,
  });
}

/**
 * Cloudflare 固有の `request.cf` を使う例。
 * エッジのどこで実行されたか、クライアントの国などが取れる。
 * `wrangler dev` ではダミー値が入るが、環境によっては undefined になりうるので
 * 必ず存在チェックしてから使う。
 */
function handleWhoami(request: Request): Response {
  const cf = request.cf;
  return json({
    ip: request.headers.get("cf-connecting-ip") ?? "(不明)",
    userAgent: request.headers.get("user-agent"),
    country: cf?.country ?? "(不明)",
    city: cf?.city ?? "(不明)",
    colo: cf?.colo ?? "(不明)",
  });
}

/** POST された JSON をそのまま返す例。失敗を握りつぶさず 400 で返す */
async function handleEcho(request: Request): Promise<Response> {
  if (request.method !== "POST") {
    return json({ error: "Method Not Allowed", allowed: ["POST"] }, 405);
  }

  let body: unknown;
  try {
    body = await request.json();
  } catch (cause) {
    return json(
      { error: "リクエストボディが正しい JSON ではありません", detail: String(cause) },
      400,
    );
  }

  return json({ received: body, receivedAt: new Date().toISOString() });
}

/** JSON レスポンスを組み立てる小さなヘルパー */
function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data, null, 2), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });
}

/** ctx.waitUntil に渡す非同期処理の例 */
async function logAccess(path: string): Promise<void> {
  // 実運用では外部の分析サービスに送るなど。ここでは標準出力に出すだけ。
  console.log(`[access] ${new Date().toISOString()} ${path}`);
}
