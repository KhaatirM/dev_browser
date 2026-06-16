#!/usr/bin/env node
/**
 * CDP smoke test — run while chrome is listening on --remote-debugging-port=9222
 * Usage: node engine/scripts/cdp-smoke.mjs [port]
 *
 * Dependency-free (Node 18+ fetch only). For full Runtime.evaluate, use Playwright.
 */
const port = process.argv[2] ?? "9222";
const base = `http://127.0.0.1:${port}`;

async function main() {
  const versionRes = await fetch(`${base}/json/version`);
  if (!versionRes.ok) {
    throw new Error(`CDP /json/version failed: ${versionRes.status}`);
  }
  const version = await versionRes.json();
  if (!version["Protocol-Version"]) {
    throw new Error("Missing Protocol-Version in /json/version");
  }
  console.log("Browser:", version.Browser ?? "(unknown)");
  console.log("Protocol:", version["Protocol-Version"]);

  const listRes = await fetch(`${base}/json/list`);
  if (!listRes.ok) {
    throw new Error(`CDP /json/list failed: ${listRes.status}`);
  }
  const targets = await listRes.json();
  if (!Array.isArray(targets)) {
    throw new Error("/json/list did not return an array");
  }
  console.log("Targets:", targets.length);

  const newRes = await fetch(`${base}/json/new?about:blank`, { method: "PUT" });
  if (!newRes.ok) {
    throw new Error(`CDP /json/new failed: ${newRes.status}`);
  }
  const target = await newRes.json();
  if (!target.webSocketDebuggerUrl) {
    throw new Error("New target missing webSocketDebuggerUrl");
  }
  console.log("WebSocket URL:", target.webSocketDebuggerUrl);

  console.log("CDP smoke: PASS");
}

main().catch((err) => {
  console.error("CDP smoke: FAIL —", err.message);
  process.exit(1);
});
