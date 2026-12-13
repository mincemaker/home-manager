// No herdr imports, so `node rows.test.mjs` can run these.

export const STATUS_KEYS = { b: "blocked", w: "working", i: "idle", d: "done" };

// One row per terminal pane, grouped by space, in tab order.
export function buildSections(panes, spaces) {
  return spaces.map((space) => ({
    space,
    rows: space.tabs.flatMap((tab) =>
      panes
        .filter((p) => p.tab === tab.id && p.terminal)
        .map((p) => ({ pane: p.pane, space, tab, label: p.name ?? p.title, cwd: p.cwd, branch: p.branch, status: p.status })),
    ),
  }));
}

export function visible(sections, { query, filter }) {
  const q = query.toLowerCase();
  const keep = (r) =>
    (filter === "all" || r.status === filter) &&
    (!q || [r.label, r.tab.name, r.space.name, r.branch ?? "", r.cwd ?? ""].join(" ").toLowerCase().includes(q));
  return sections.map((s) => ({ space: s.space, rows: s.rows.filter(keep) })).filter((s) => s.rows.length);
}

// The row under the cursor, or the first one when the cursor's pane is filtered out or gone.
export function current(sections, cursor) {
  const flat = sections.flatMap((s) => s.rows);
  return flat.find((r) => r.pane === cursor) ?? flat[0] ?? null;
}

const clamp = (i, n) => Math.max(0, Math.min(n - 1, i));

export function step(sections, cursor, by) {
  const flat = sections.flatMap((s) => s.rows);
  if (!flat.length) return null;
  const i = Math.max(0, flat.findIndex((r) => r.pane === cursor));
  return flat[clamp(i + by, flat.length)].pane;
}

// First row of the neighbouring space section.
export function jump(sections, cursor, by) {
  if (!sections.length) return null;
  const i = Math.max(0, sections.findIndex((s) => s.rows.some((r) => r.pane === cursor)));
  return sections[clamp(i + by, sections.length)].rows[0].pane;
}
