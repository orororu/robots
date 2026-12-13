//// Small building blocks: buttons, text lines, tab rows. They work with any
//// message type.

import gleam/int
import gleam/list
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import lustre/event

pub fn button(label: String, msg: msg) -> Element(msg) {
  html.button([attribute.class("card"), event.on_click(msg)], [
    element.text(label),
  ])
}

pub fn button_class(label: String, class: String, msg: msg) -> Element(msg) {
  html.button([attribute.class("card " <> class), event.on_click(msg)], [
    element.text(label),
  ])
}

pub fn text(class: String, content: String) -> Element(msg) {
  html.pre([attribute.class(class)], [element.text(content)])
}

pub fn picked(yes: Bool) -> String {
  case yes {
    True -> "picked"
    False -> ""
  }
}

/// A row of tabs at the top of a screen: (label, active, message).
pub fn tabs(items: List(#(String, Bool, msg))) -> Element(msg) {
  html.div(
    [attribute.class("tabs")],
    list.map(items, fn(item) {
      let #(label, active, msg) = item
      button_class(
        label,
        case active {
          True -> "tab active"
          False -> "tab"
        },
        msg,
      )
    }),
  )
}

/// A table: a header row, then rows (`table_row`, `table_group`). The last
/// column (a price) is right-aligned.
pub fn table(headers: List(String), rows: List(Element(msg))) -> Element(msg) {
  html.table([attribute.class("list")], [
    html.thead([], [
      html.tr([], list.map(headers, fn(h) { html.th([], [element.text(h)]) })),
    ]),
    html.tbody([], rows),
  ])
}

/// A row to select: clicking it sends `msg`.
pub fn table_row(
  cells: List(String),
  selected: Bool,
  msg: msg,
) -> Element(msg) {
  html.tr(
    [attribute.class("clickable " <> picked(selected)), event.on_click(msg)],
    list.map(cells, fn(c) { html.td([], [element.text(c)]) }),
  )
}

/// A heading row across all `columns`.
pub fn table_group(title: String, columns: Int) -> Element(msg) {
  html.tr([attribute.class("group")], [
    html.td([attribute.attribute("colspan", int.to_string(columns))], [
      element.text(title),
    ]),
  ])
}

/// A row that can't be selected (an empty slot), shown dim.
pub fn table_note(cells: List(String)) -> Element(msg) {
  html.tr(
    [attribute.class("dim")],
    list.map(cells, fn(c) { html.td([], [element.text(c)]) }),
  )
}

/// A row only to read.
pub fn table_plain(cells: List(String)) -> Element(msg) {
  html.tr([], list.map(cells, fn(c) { html.td([], [element.text(c)]) }))
}

// ROW BUTTONS -------------------------------------------------------------------
// A picked row opens a strip of buttons right under it: what can be done
// with it.

/// A row (or list item) to pick: whether it's picked, what clicking it
/// sends, and the buttons it opens while picked.
pub type Choice(msg) {
  Choice(selected: Bool, msg: msg, actions: List(Element(msg)))
}

/// A row to pick that opens no buttons.
pub fn choice(selected: Bool, msg: msg) -> Choice(msg) {
  Choice(selected:, msg:, actions: [])
}

/// A table row to pick; picked, its buttons open in a row under it.
pub fn choice_row(cells: List(String), c: Choice(msg)) -> Element(msg) {
  let row = table_row(cells, c.selected, c.msg)
  case c.selected, c.actions {
    True, [_, ..] ->
      element.fragment([
        row,
        html.tr([attribute.class("rowactions")], [
          html.td(
            [attribute.attribute("colspan", int.to_string(list.length(cells)))],
            [html.div([attribute.class("rowbuttons")], c.actions)],
          ),
        ]),
      ])
    _, _ -> row
  }
}

/// An item of a list to pick (a line of text); picked, its buttons open
/// under it.
pub fn choice_item(
  label: String,
  class: String,
  c: Choice(msg),
) -> Element(msg) {
  let item = button_class(label, class <> " " <> picked(c.selected), c.msg)
  case c.selected, c.actions {
    True, [_, ..] ->
      element.fragment([
        item,
        html.div([attribute.class("rowbuttons listbuttons")], c.actions),
      ])
    _, _ -> item
  }
}

/// A button for what's picked: "Install on Tinker", "Buy · 45 scrap".
pub fn act(label: String, msg: msg) -> Element(msg) {
  html.button([attribute.class("act"), event.on_click(msg)], [
    element.text(label),
  ])
}

/// A button that gives something up: "Sell · +22 scrap".
pub fn act_bad(label: String, msg: msg) -> Element(msg) {
  html.button([attribute.class("act bad"), event.on_click(msg)], [
    element.text(label),
  ])
}

/// A line of text among buttons: why one is missing, or whether it works.
pub fn note(class: String, content: String) -> Element(msg) {
  html.span([attribute.class("note " <> class)], [element.text(content)])
}

// SCREENS AND THE DOCK ----------------------------------------------------------
// Every screen but a battle in progress has a dock pinned to the bottom: a
// line about what's picked, buttons for the screen, and the way out last.

/// A screen: what it shows, and its dock.
pub type Screen(msg) {
  Screen(body: List(Element(msg)), dock: Dock(msg))
}

/// What a screen's dock holds: a line of text (what's picked, what to do),
/// buttons for the whole screen, and the ways out (gold, last; Enter takes
/// the way out when there's one).
pub type Dock(msg) {
  Dock(note: String, buttons: List(Element(msg)), exits: List(#(String, msg)))
}

pub fn screen(
  body: List(Element(msg)),
  note: String,
  buttons: List(Element(msg)),
  exits: List(#(String, msg)),
) -> Screen(msg) {
  Screen(body:, dock: Dock(note:, buttons:, exits:))
}

/// A screen with no dock (a battle in progress).
pub fn bare(body: Element(msg)) -> Screen(msg) {
  Screen(body: [body], dock: Dock(note: "", buttons: [], exits: []))
}

pub fn map_screen(s: Screen(a), f: fn(a) -> b) -> Screen(b) {
  Screen(
    body: list.map(s.body, element.map(_, f)),
    dock: Dock(
      note: s.dock.note,
      buttons: list.map(s.dock.buttons, element.map(_, f)),
      exits: list.map(s.dock.exits, fn(e) { #(e.0, f(e.1)) }),
    ),
  )
}

/// What Enter does on a screen: its way out, when it has just one.
pub fn exit(s: Screen(msg)) -> Result(msg, Nil) {
  case s.dock.exits {
    [#(_, msg)] -> Ok(msg)
    _ -> Error(Nil)
  }
}

pub fn has_dock(s: Screen(msg)) -> Bool {
  s.dock.note != "" || s.dock.buttons != [] || s.dock.exits != []
}

/// The dock, pinned to the bottom; `flash` is news to show above it.
pub fn view_dock(dock: Dock(msg), flash: String) -> Element(msg) {
  let exits = case dock.exits {
    [#(label, msg)] -> [go(label <> " ⏎", msg)]
    many -> list.map(many, fn(e) { go(e.0, e.1) })
  }
  html.div([attribute.class("dock")], [
    html.div([attribute.class("dockinner")], [
      case flash {
        "" -> element.none()
        _ ->
          html.div([attribute.class("dockflash")], [element.text("! " <> flash)])
      },
      html.div([attribute.class("docknote")], [element.text(dock.note)]),
      html.div(
        [attribute.class("dockbuttons")],
        list.append(dock.buttons, exits),
      ),
    ]),
  ])
}

/// The way out: gold.
fn go(label: String, msg: msg) -> Element(msg) {
  html.button([attribute.class("go"), event.on_click(msg)], [
    element.text(label),
  ])
}
