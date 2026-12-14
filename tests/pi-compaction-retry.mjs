// Test for the pi compaction-retry extension (pi.nix: piCompactionRetrySource).
//
// Seam: pi's public RPC surface (`compact`, `get_state`) plus the payloads the
// summarization call actually sends. Nothing internal is reached into.
// Wired into `nix flake check` as checks.pi-compaction-retry; standalone:
//
//   PI_BIN=$(command -v pi) EXTENSION=/path/to/pi-compaction-retry.ts node tests/pi-compaction-retry.mjs
//
// The mock provider copies what was recorded from the Protei gateway
// (vllm-0.34.0): the total completion is cut at 16384 tokens whatever max_tokens
// asks for, reasoning tokens are counted inside that total, and the cut-off reply
// comes back with finish_reason="length". That cut is what pi reports as
// "Compaction failed: Summarization failed: generation hit the token cap and the
// summary is incomplete".
import { spawn } from "node:child_process";
import fs from "node:fs";
import http from "node:http";
import crypto from "node:crypto";

const PI_BIN = process.env.PI_BIN ?? "pi";
const EXTENSION = process.env.EXTENSION ?? "";
const ROOT = process.env.TMPDIR ?? "/tmp/pi-compaction-retry-test";

// Recorded gateway ceiling and the summary sizes real sessions produce.
const CEILING = 16384;
const REASONING_WANTED = 9000; // real compactions: reasoning_tokens 5543..9827
const ANSWER_WANTED = 12000; // a 50k-char summary
const CONFIGURED_HIGH_BUDGET = 6144; // settings.json thinkingBudgets.high

const results = [];
const check = (name, ok, detail) => {
  results.push({ name, ok, detail });
  console.log(`${ok ? "PASS" : "FAIL"} ${name}${detail ? " — " + detail : ""}`);
};

// ---------------------------------------------------------------- mock provider
function startMock(port) {
  const requests = [];
  let mode = "cut";
  const server = http.createServer(async (req, res) => {
    const body = await new Promise((resolve) => {
      let data = "";
      req.on("data", (c) => (data += c));
      req.on("end", () => resolve(data));
    });
    const parsed = JSON.parse(body || "{}");
    const thinking = !!parsed.chat_template_kwargs?.enable_thinking;
    const budget = parsed.thinking_token_budget ?? 0;
    // shortcut: pi's summarizer call carries only its own few messages, a real
    // turn carries the whole history. If pi starts summarizing in <=3 messages
    // again, key this off the prompt text instead.
    const summarizing = (parsed.messages ?? []).length <= 3;
    requests.push({
      kind: summarizing ? "summarize" : "turn",
      thinking,
      budget,
      maxTokens: parsed.max_tokens ?? null,
    });

    const wanted = summarizing ? ANSWER_WANTED : 50;
    const reasoning = thinking ? (summarizing ? REASONING_WANTED : Math.min(budget, 200)) : 0;
    const room = Math.max(0, CEILING - reasoning);
    let answer = Math.min(wanted, room);
    let finish = answer < wanted ? "length" : "stop";
    if (summarizing && mode === "toolcall") {
      answer = 10;
      finish = "stop";
    }
    const send = (o) => res.write(`data: ${JSON.stringify(o)}\n\n`);
    const chunk = (delta, finish_reason = null) =>
      send({ id: "c", object: "chat.completion.chunk", created: 1, model: parsed.model, choices: [{ index: 0, delta, finish_reason }] });
    const piece = (key, tokens) => {
      const text = Array.from({ length: tokens }, () => ` ${key.slice(0, 4)}`).join("");
      for (let i = 0; i < text.length; i += 4096) chunk({ [key]: text.slice(i, i + 4096) });
    };
    res.writeHead(200, { "content-type": "text/event-stream", "cache-control": "no-cache" });
    chunk({ role: "assistant", content: "" });
    if (summarizing && mode === "toolcall") {
      chunk({
        tool_calls: [{ index: 0, id: "call_1", type: "function", function: { name: "read", arguments: '{"path":"x"}' } }],
      });
    } else {
      piece("reasoning_content", reasoning);
      piece("content", answer);
    }
    chunk({}, finish);
    send({
      id: "c",
      object: "chat.completion.chunk",
      created: 1,
      model: parsed.model,
      choices: [],
      // pi decides on auto-compaction from the usage we report, so report the
      // request size the way a real backend does
      usage: { prompt_tokens: Math.ceil(body.length / 4), completion_tokens: reasoning + answer },
    });
    res.write("data: [DONE]\n\n");
    res.end();
  });
  return new Promise((resolve) =>
    server.listen(port, "127.0.0.1", () =>
      resolve({
        port: server.address().port,
        requests,
        setMode: (m) => (mode = m),
        close: () => server.close(),
      }),
    ),
  );
}

// ---------------------------------------------------------------- test fixtures
function writeAgentDir(port, contextWindow) {
  const dir = `${ROOT}/agent-${contextWindow}`;
  fs.mkdirSync(`${dir}/sessions`, { recursive: true });
  fs.writeFileSync(
    `${dir}/settings.json`,
    JSON.stringify({
      defaultProvider: "Mock",
      defaultModel: "mock-model",
      defaultThinkingLevel: "high",
      quietStartup: true,
      compaction: { keepRecentTokens: 20000, reserveTokens: 34000 },
      thinkingBudgets: { low: 2048, medium: 4096, high: CONFIGURED_HIGH_BUDGET },
      packages: [],
      extensionChangelogVersions: {},
    }),
  );
  // mirrors the real Protei agent_proteya entry, pointed at the mock
  fs.writeFileSync(
    `${dir}/models.json`,
    JSON.stringify({
      providers: {
        Mock: {
          api: "openai-completions",
          apiKey: "sk-mock",
          baseUrl: `http://127.0.0.1:${port}`,
          models: [
            {
              id: "mock-model",
              name: "Mock Coding",
              api: "openai-completions",
              provider: "Mock",
              contextWindow,
              maxTokens: 32768,
              reasoning: true,
              input: ["text"],
              cost: { input: 0, output: 0, cacheRead: 0, cacheWrite: 0 },
              thinkingLevelMap: { off: "none", minimal: null, low: "low", medium: "medium", high: "high", xhigh: null, max: null },
              compat: {
                supportsDeveloperRole: false,
                thinkingFormat: "chat-template",
                thinkingTokenBudgetField: "thinking_token_budget",
                chatTemplateKwargs: {
                  enable_thinking: { $var: "thinking.enabled" },
                  reasoning_effort: { $var: "thinking.effort", omitWhenOff: true },
                },
              },
              type: "chat",
            },
          ],
        },
      },
    }),
  );
  return dir;
}

// A long multi-turn session: enough content that compaction has something to do.
function writeFixture(contentChars) {
  const file = `${ROOT}/fixture-${contentChars}.jsonl`;
  const lines = [];
  let parent = null;
  const now = Date.now();
  const push = (entry) => {
    entry.id = crypto.randomBytes(4).toString("hex");
    entry.parentId = parent;
    entry.timestamp = new Date(now).toISOString();
    parent = entry.id;
    lines.push(JSON.stringify(entry));
  };
  push({ type: "session", version: 3, id: crypto.randomUUID(), timestamp: new Date(now).toISOString(), cwd: ROOT });
  push({ type: "model_change", provider: "Mock", modelId: "mock-model" });
  push({ type: "thinking_level_change", thinkingLevel: "high" });
  push({ type: "message", message: { role: "system", content: "You are a coding assistant.", sections: {}, toolsAdded: [], timestamp: now } });
  push({ type: "message", message: { role: "user", content: [{ type: "text", text: "Check the Postgres roles integrity." }], timestamp: now } });
  const per = 4000;
  const filler = "x".repeat(per);
  for (let i = 0; i < Math.ceil(contentChars / per); i++) {
    if (i > 0 && i % 40 === 0) {
      push({ type: "message", message: { role: "user", content: [{ type: "text", text: `turn ${i}: continue` }], timestamp: now } });
    }
    const callId = `call_${i}`;
    push({
      type: "message",
      message: {
        role: "assistant",
        content: [{ type: "toolCall", id: callId, name: "read", arguments: { path: `/repo/f-${i}.go` } }],
        provider: "Mock",
        model: "mock-model",
        api: "openai-completions",
        thinkingLevel: "high",
        stopReason: "toolUse",
        timestamp: now,
        usage: { input: per / 4, output: 20, cacheRead: 0, cacheWrite: 0, reasoning: 0, totalTokens: per / 4 + 20, cost: {} },
      },
    });
    push({
      type: "message",
      message: {
        role: "toolResult",
        toolCallId: callId,
        toolName: "read",
        isError: false,
        content: [{ type: "text", text: `${i}: ${filler}` }],
        details: { exit_code: 0 },
        timestamp: now,
      },
    });
  }
  fs.writeFileSync(file, lines.map((l) => l + "\n").join(""));
  return file;
}

// ---------------------------------------------------------------- pi RPC driver
function runPi(agentDir, fixture, withExtension) {
  const args = [
    "--agent-dir", agentDir,
    "--session-dir", `${agentDir}/sessions`,
    "--no-extensions", "--no-mcp", "--no-skills", "--no-prompt-templates", "--no-themes",
    "--no-context-files", "--no-approve",
    "--model", "Mock/mock-model",
    "--thinking", "high",
    "--fork", fixture,
    "--mode", "rpc",
  ];
  if (withExtension) args.splice(args.indexOf("--no-extensions") + 1, 1, "-e", EXTENSION);
  const child = spawn(PI_BIN, args, { cwd: ROOT, stdio: ["pipe", "pipe", "pipe"] });
  const events = [];
  let buf = "";
  child.stdout.on("data", (d) => {
    buf += d.toString();
    let i;
    while ((i = buf.indexOf("\n")) >= 0) {
      const line = buf.slice(0, i).trim();
      buf = buf.slice(i + 1);
      try {
        events.push(JSON.parse(line));
      } catch {}
    }
  });
  const stderr = [];
  child.stderr.on("data", (d) => stderr.push(d.toString()));
  const send = (o) => child.stdin.write(JSON.stringify(o) + "\n");
  const wait = async (pred, ms) => {
    const t0 = Date.now();
    while (Date.now() - t0 < ms) {
      if (pred(events)) return true;
      await new Promise((r) => setTimeout(r, 100));
    }
    return false;
  };
  return { child, events, stderr, send, wait, args };
}

const summarizeRounds = (mock) => mock.requests.filter((r) => r.kind === "summarize");

const mock = await startMock(0);
const makeProfile = (contentChars, contextWindow) => ({
  fixture: writeFixture(contentChars),
  agentDir: writeAgentDir(mock.port, contextWindow),
});
const main = makeProfile(500000, 262144);

async function compactOnce({ mode, withExtension, profile = main }) {
  mock.requests.length = 0;
  mock.setMode(mode);
  const pi = runPi(profile.agentDir, profile.fixture, withExtension);
  pi.send({ id: 1, type: "set_model", provider: "Mock", modelId: "mock-model" });
  await pi.wait((e) => e.some((x) => x.type === "response" && x.command === "set_model"), 30000);
  pi.send({ id: 2, type: "compact" });
  await pi.wait((e) => e.some((x) => x.type === "response" && x.command === "compact"), 120000);
  // let a retry (if any) run and the level get restored
  await new Promise((r) => setTimeout(r, 1500));
  pi.send({ id: 3, type: "get_state" });
  await pi.wait((e) => e.some((x) => x.type === "response" && x.command === "get_state"), 20000);
  await new Promise((r) => setTimeout(r, 300));
  pi.child.kill("SIGTERM");
  return {
    events: pi.events,
    stderr: pi.stderr.join(""),
    rounds: summarizeRounds(mock),
    compactionEnd: pi.events.filter((e) => e.type === "compaction_end"),
    compactResponse: pi.events.find((e) => e.type === "response" && e.command === "compact"),
    state: pi.events.find((e) => e.type === "response" && e.command === "get_state")?.data,
  };
}

// 1. the bug itself: the gateway cuts the summary, pi reports the token cap
{
  const r = await compactOnce({ mode: "cut", withExtension: false });
  const err = r.compactionEnd.find((e) => (e.errorMessage ?? "").includes("hit the token cap"));
  check(
    "without the extension a cut summary fails with the token-cap error",
    err !== undefined && r.rounds.length === 1 && r.rounds[0].thinking === true,
    `rounds=${r.rounds.length} thinking=${r.rounds.map((x) => x.thinking)} error=${err?.errorMessage ?? "none"}`,
  );
}

// 2. the fix: retry once, with reasoning off, and the level goes back
if (EXTENSION) {
  const r = await compactOnce({ mode: "cut", withExtension: true });
  const firstFailed = r.compactionEnd.some((e) => (e.errorMessage ?? "").includes("hit the token cap"));
  const ok = r.compactResponse?.success === true || r.compactionEnd.some((e) => e.result);
  // pi may split one summarization into several calls; what must hold is that the
  // first attempt ran with reasoning, everything retried ran without it.
  check(
    "with the extension compaction succeeds on the retry, and the retry runs without reasoning",
    firstFailed && ok && r.rounds.length > 1 && r.rounds[0].thinking === true && r.rounds.slice(1).every((x) => x.thinking === false),
    `rounds=${r.rounds.length} thinking=${r.rounds.map((x) => x.thinking)} firstFailed=${firstFailed} success=${ok}`,
  );
  check(
    "the thinking level is restored after the retry",
    r.state?.thinkingLevel === "high",
    `thinkingLevel=${r.state?.thinkingLevel}`,
  );
}

// 3. only this error is retried
if (EXTENSION) {
  const r = await compactOnce({ mode: "toolcall", withExtension: true });
  const otherFailure = r.compactionEnd.some((e) => (e.errorMessage ?? "").includes("tool"));
  check(
    "a different summarization failure is not retried",
    otherFailure && r.rounds.length === 1 && r.state?.thinkingLevel === "high",
    `rounds=${r.rounds.length} thinking=${r.rounds.map((x) => x.thinking)} errors=${r.compactionEnd.map((e) => e.errorMessage).join("|")}`,
  );
}

// 4. automatic compaction must not be re-triggered from the failure: pi runs it
//    mid-turn and ctx.compact() would abort the user's turn.
if (EXTENSION) {
  const profile = makeProfile(240000, 90000); // over the auto threshold, under overflow
  mock.requests.length = 0;
  mock.setMode("cut");
  const pi = runPi(profile.agentDir, profile.fixture, true);
  pi.send({ id: 1, type: "set_model", provider: "Mock", modelId: "mock-model" });
  pi.send({ id: 2, type: "prompt", message: "continue" });
  await pi.wait((e) => e.some((x) => x.type === "agent_settled"), 120000);
  await new Promise((r) => setTimeout(r, 1000));
  pi.send({ id: 3, type: "get_state" });
  await pi.wait((e) => e.some((x) => x.type === "response" && x.command === "get_state"), 20000);
  await new Promise((r) => setTimeout(r, 300));
  pi.child.kill("SIGTERM");
  const autoFailed = pi.events.some(
    (e) => e.type === "compaction_end" && e.reason !== "manual" && (e.errorMessage ?? "").includes("hit the token cap"),
  );
  const manualStarted = pi.events.some((e) => e.type === "compaction_start" && e.reason === "manual");
  const settled = pi.events.some((e) => e.type === "agent_settled");
  const state = pi.events.find((e) => e.type === "response" && e.command === "get_state")?.data;
  check(
    "a failed automatic compaction is not retried by the extension and the turn is left alone",
    autoFailed && !manualStarted && settled && state?.thinkingLevel === "high",
    `autoFailed=${autoFailed} manualStarted=${manualStarted} settled=${settled} thinkingLevel=${state?.thinkingLevel}`,
  );
}

mock.close();
const failed = results.filter((r) => !r.ok);
console.log(`\n${results.length - failed.length}/${results.length} passed`);
process.exit(failed.length > 0 ? 1 : 0);
