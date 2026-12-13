import { View, div } from "gpui-kit";
import { v_flex, h_flex } from "gpui-base";
import { closeOverlay, focused, hc, nextCommand, panes, props, run, theme } from "herdr";

// Edit these two things to make the example yours. Only repeatable actions
// start a timer: the first key after Ctrl+Z can take as long as you like.
const REPEAT_MS = 500;
// Mirrors ~/.tmux.conf. "C-x" means Ctrl+x after the prefix.
const BINDINGS = [
  ["c", "New tab", "tab.new"],
  ["2", "Split down", "pane.split", { direction: "down" }],
  ["3", "Split right", "pane.split", { direction: "right" }],
  ["C-n", "Next tab", "tab.next", {}, true],
  ["n", "Next tab", "tab.next", {}, true],
  ["p", "Previous tab", "tab.prev", {}, true],
  ["k", "Close pane", "pane.close"],
  ["K", "Close tab", "tab.close"],
  ["A", "Rename tab", "tab.rename"],
  ["w", "Picker", "mod.open", { name: "picker" }],
  ["g", "Go to pane", "mod.open", { name: "goto" }],
  ["b", "Go to pane", "mod.open", { name: "goto" }],
  ["y", "Search terminal", "terminal.search"],
  ["z", "Zoom pane", "pane.zoom"],
  ["o", "Next pane", nextPane],
  // ponytail: Herdr has no pane resize, so tmux's C-hjkl resize becomes focus.
  ["C-h", "Focus left", "pane.go", { direction: "left" }, true],
  ["C-j", "Focus down", "pane.go", { direction: "down" }, true],
  ["C-k", "Focus up", "pane.go", { direction: "up" }, true],
  ["C-l", "Focus right", "pane.go", { direction: "right" }, true],
  ["left", "Focus left", "pane.go", { direction: "left" }, true],
  ["down", "Focus down", "pane.go", { direction: "down" }, true],
  ["up", "Focus up", "pane.go", { direction: "up" }, true],
  ["right", "Focus right", "pane.go", { direction: "right" }, true],
  [")", "Next space", "space.next", {}, true],
  ["(", "Previous space", "space.prev", {}, true],
  ["d", "Minimize window", "window.minimize"],
];

// tmux's select-pane -t :.+ : the next pane of this tab, wrapping.
function nextPane() {
  const f = focused();
  const ps = panes().filter((p) => p.tab === f?.tab);
  const i = ps.findIndex((p) => p.focused);
  if (ps.length > 1) run("pane.focus", { pane: ps[(i + 1) % ps.length].pane });
}

function forwardKey(e, key) {
  if (["enter", "tab", "backspace", "left", "right", "up", "down", "space"].includes(e.key)) return e.key;
  if (key === " ") return "space";
  if (/^[A-Z]$/.test(key)) return `shift+${key.toLowerCase()}`;
  if (key.length === 1 && "abcdefghijklmnopqrstuvwxyz0123456789`\\[],=-.';/".includes(key)) return key === "\\" ? "backslash" : key;
  return null;
}

export default class TmuxPrefix extends View {
  init(_props, cx) {
    this.handle = cx.focus_handle();
    this.handle.focus();
    this.repeat = false;
    this.generation = 0;
    this.all = false;
    // The mod-specific key binding beats the global opener while we're open.
    cx.spawn(async (cx) => {
      for (;;) {
        await nextCommand();
        this.sendPrefix(cx);
      }
    });
  }

  dismiss() {
    closeOverlay(props().overlay);
  }

  send(key, cx) {
    this.generation++;
    const terminal = focused()?.terminal;
    if (!terminal) return this.dismiss();
    // hc starts its subprocess at the call, before closing cancels this view's tasks.
    const pending = hc(["keys", terminal, key]);
    cx.spawn(async () => {
      const result = await pending;
      if (result.code !== 0) console.log(`tmux-prefix: ${result.stderr}`);
    });
    this.dismiss();
  }

  sendPrefix(cx) {
    this.send("ctrl+z", cx);
  }

  key(e, cx) {
    cx.stop_propagation();
    const m = e.modifiers;
    if (e.key === "escape") return this.dismiss();
    if (m.control && e.key === "z") return this.sendPrefix(cx);
    const plain = !m.control && !m.alt && !m.platform;
    const ctrl = m.control && !m.alt && !m.platform && !m.shift;
    const key = plain ? (e.key_char ?? (m.shift && e.key.length === 1 ? e.key.toUpperCase() : e.key)) : ctrl ? `C-${e.key}` : e.key;
    if (plain && key === "?") {
      this.all = !this.all;
      this.repeat = false;
      this.generation++;
      cx.notify();
      return;
    }
    const binding = (plain || ctrl) && BINDINGS.find((b) => b[0] === key);
    if (!binding) {
      const forwarded = this.repeat && plain && forwardKey(e, key);
      if (forwarded) return this.send(forwarded, cx);
      return this.dismiss();
    }
    const [, , command, args = {}, repeatable = false] = binding;
    if (!repeatable) this.dismiss();
    if (typeof command === "function") command();
    else run(command, args);
    if (repeatable) {
      this.repeat = true;
      const generation = ++this.generation;
      cx.timer.after(REPEAT_MS, () => {
        if (this.generation === generation) this.dismiss();
      });
      cx.notify();
    }
  }

  render() {
    const t = theme();
    const rows = this.all ? BINDINGS : BINDINGS.filter(([key]) => !["left", "right", "up", "down"].includes(key));
    return v_flex().id("tmux-prefix").track_focus(this.handle)
      .on_key_down((e, cx) => this.key(e, cx))
      .p(14).gap(8).bg(t.popover).text_color(t.foreground).text_size(12)
      .child(h_flex().justify_between().child(div().font_semibold().child(this.repeat ? `Repeat · ${REPEAT_MS} ms` : "Ctrl+Z · waiting for a key"))
        .child(div().text_color(t.muted).child("Esc cancel · ^Z send prefix")))
      .child(v_flex().h(280).min_h(0).overflow_y_scrollbar().children(rows.map(([key, label, , , repeatable]) =>
        h_flex().h(20).flex_none().items_center().gap(12).child(div().w(40).text_color(t.accent).child(key))
          .child(div().flex_1().child(label)).child(div().text_color(t.dim).child(repeatable ? "repeat" : "")))))
      .child(div().text_color(t.muted).child("arrows focus · ? all bindings"));
  }
}
