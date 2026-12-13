// node rows.test.mjs
import assert from "node:assert/strict";
import { buildSections, current, jump, step, visible } from "./rows.js";

const tab = (id, index, name) => ({ id, index, name });
const spaces = [
  { id: "s1", name: "dotfiles", tabs: [tab("t1", 1, "main"), tab("t2", 2, "logs")] },
  { id: "s2", name: "herdr", tabs: [tab("t3", 1, "dev")] },
  { id: "s3", name: "empty", tabs: [] },
];
const pane = (pane, t, extra = {}) => ({ pane, tab: t, terminal: `term-${pane}`, title: pane, name: null, cwd: null, branch: null, status: null, ...extra });
const panes = [
  pane("p2", "t2", { status: "done" }),
  pane("p1", "t1", { status: "blocked", cwd: "/home/x/dotfiles" }),
  pane("m1", "t1", { terminal: null }),
  pane("p3", "t3", { name: "server", branch: "feat/goto" }),
];

const all = buildSections(panes, spaces);
assert.deepEqual(all.map((s) => s.rows.map((r) => r.pane)), [["p1", "p2"], ["p3"], []], "mod pane dropped, tab order kept");
assert.equal(all[1].rows[0].label, "server", "pane name beats title");

const shown = (state) => visible(all, { query: "", filter: "all", ...state }).map((s) => s.rows.map((r) => r.pane));
assert.deepEqual(shown({}), [["p1", "p2"], ["p3"]], "empty sections hidden");
assert.deepEqual(shown({ filter: "blocked" }), [["p1"]]);
assert.deepEqual(shown({ query: "GOTO" }), [["p3"]], "branch searched, case ignored");
assert.deepEqual(shown({ query: "logs" }), [["p2"]], "tab name searched");
assert.deepEqual(shown({ query: "herdr" }), [["p3"]], "space name searched");

const v = visible(all, { query: "", filter: "all" });
assert.equal(current(v, "gone").pane, "p1", "missing cursor falls to first row");
assert.equal(step(v, "p2", 1), "p3", "down crosses sections");
assert.equal(step(v, "p3", 1), "p3", "clamped at end");
assert.equal(step(v, "gone", 1), "p2", "missing cursor counts from first row");
assert.equal(jump(v, "p2", 1), "p3");
assert.equal(jump(v, "p3", -1), "p1", "jump lands on section's first row");
assert.equal(step([], null, 1), null);
console.log("ok");
