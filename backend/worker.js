// Cloudflare Worker. Secrets: ANTHROPIC_API_KEY, APP_TOKEN
const reply = (body, status = 200) => Response.json(body, { status });

export default {
  async fetch(request, env) {
    if (request.method !== "POST") return reply({ error: "POST only" }, 405);
    if (!env.APP_TOKEN || request.headers.get("x-app-token") !== env.APP_TOKEN)
      return reply({ error: "Wrong app token" }, 401);
    let body;
    try { body = await request.json(); } catch { return reply({ error: "Bad JSON" }, 400); }
    const { question, context = "" } = body ?? {};
    if (typeof question !== "string" || !question || question.length > 2000 ||
        typeof context !== "string" || context.length > 30000)
      return reply({ error: "Question or data too long or missing" }, 400);

    const res = await fetch("https://api.anthropic.com/v1/messages", {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-api-key": env.ANTHROPIC_API_KEY,
        "anthropic-version": "2023-06-01",
      },
      body: JSON.stringify({
        model: "claude-sonnet-5-6",
        max_tokens: 1000,
        system: "You help an eFootball Mobile player. Use only the supplied data for player, pack and coin facts. " +
          "Say when data is missing or marked sample. Never promise an Epic or claim spin time or hidden tricks change odds.",
        messages: [{ role: "user", content: `My data:\n${context}\n\nQuestion: ${question}` }],
      }),
    });
    if (!res.ok) return reply({ error: `AI service error ${res.status}` }, 502);
    const data = await res.json();
    return reply({ answer: data.content.filter(b => b.type === "text").map(b => b.text).join("\n") });
  },
};
