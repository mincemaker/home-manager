// Go to any terminal pane in any space, like herdr's TUI goto.

import { View, div, svg } from "gpui-kit";
import { v_flex, h_flex, ScrollHandle } from "gpui-base";
import { closeOverlay, focused, panes, props, run, spaces, theme } from "herdr";
import { STATUS_KEYS, buildSections, current, jump, step, visible } from "./rows.js";

export default class Goto extends View {
  init(_props, cx) {
    this.handle = cx.focus_handle();
    this.handle.focus();
    this.scroll = ScrollHandle.new();
    this.cursor = focused()?.pane ?? null;
    this.query = "";
    this.searching = false;
    this.filter = "all";
  }

  sections() {
    return visible(buildSections(panes(), spaces()), { query: this.query, filter: this.filter });
  }

  close() {
    closeOverlay(props().overlay);
  }

  go(row) {
    this.close();
    if (!row) return;
    // Select the tab first so focusing a pane in another tab or space shows it.
    run("tab.select", { id: row.tab.id });
    run("pane.focus", { pane: row.pane });
  }

  key(e, cx) {
    cx.stop_propagation();
    const sections = this.sections();
    this.cursor = current(sections, this.cursor)?.pane ?? null;
    const k = e.key;
    const m = e.modifiers;
    const char = !m.control && !m.alt && !m.platform ? e.key_char : null;
    if (k === "escape") {
      if (!this.searching) return this.close();
      this.searching = false;
    } else if (k === "enter") return this.go(current(sections, this.cursor));
    else if (k === "down" || (!this.searching && char === "j")) this.cursor = step(sections, this.cursor, 1);
    else if (k === "up" || (!this.searching && char === "k")) this.cursor = step(sections, this.cursor, -1);
    else if (k === "right") this.cursor = jump(sections, this.cursor, 1);
    else if (k === "left") this.cursor = jump(sections, this.cursor, -1);
    else if (this.searching) {
      if (k === "backspace") this.query = this.query.slice(0, -1);
      else if (char) this.query += char;
    } else if (char === "/") this.searching = true;
    else if (char === "a") this.filter = "all";
    else if (STATUS_KEYS[char]) this.filter = STATUS_KEYS[char];
    cx.notify();
  }

  glyph(t, st) {
    if (st === "working") return svg("mods/workspace-chrome/spinner.svg").size(12).flex_none().text_color(t.working).spin(900);
    return div().w(12).flex_none().text_color(t[st] ?? t.dim).child(st === "idle" ? "○" : st ? "●" : "·");
  }

  render() {
    const t = theme();
    const sections = this.sections();
    const sel = current(sections, this.cursor);
    const items = [];
    for (const s of sections) {
      items.push(div().h(24).flex_none().px(10).pt(6).text_size(11).text_color(t.dim).child(s.space.name));
      for (const r of s.rows) {
        if (r === sel) this.scroll.scroll_to_item(items.length);
        items.push(
          h_flex().id(`goto-${r.pane}`).h(28).flex_none().mx(4).px(10).items_center().gap(8).rounded(7).cursor_pointer()
            .when(r === sel, (el) => el.bg(t.hover))
            .hover((st) => st.bg(t.hover))
            .on_click(() => this.go(r))
            .child(this.glyph(t, r.status))
            .child(div().flex_1().truncate().child(r.label))
            .child(div().text_color(t.muted).child(r.tab.name)),
        );
      }
    }
    const head = this.searching || this.query ? `/${this.query}${this.searching ? "▏" : ""}` : "Go to a pane";
    return v_flex().id("goto").track_focus(this.handle).size_full()
      .on_key_down((e, cx) => this.key(e, cx))
      .p(10).gap(6).bg(t.popover).text_color(t.foreground).text_size(13)
      .child(h_flex().justify_between().px(6)
        .child(div().font_semibold().child(head))
        .child(div().text_color(t.muted).text_size(12).child(`filter: ${this.filter}`)))
      .child(v_flex().flex_1().min_h(0).overflow_y_scrollbar().track_scroll(this.scroll).children(items))
      .child(div().px(6).pt(4).border_t(1).border_color(t.border).text_size(12).text_color(t.muted).truncate()
        .child(sel ? `${sel.space.name} / ${sel.tab.name}${sel.cwd ? ` · ${sel.cwd}` : ""}${sel.branch ? ` (${sel.branch})` : ""}` : "no panes"))
      .child(div().px(6).text_size(11).text_color(t.dim).child("j/k move · ←/→ space · / search · b w i d a filter · ⏎ go · esc"));
  }
}
