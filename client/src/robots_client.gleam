//// Text-mode browser client. This is the "imperative shell": it reads the
//// clock and the keyboard, feeds messages into the pure core, and renders.
//// Swapping this text view for sprites later doesn't touch the game rules.
////
//// A run (`robots/run/state`) drives the screens: the map with the garage,
//// the enemy and battle order before a battle, the battle, the repair shop,
//// and the end of the run.
////
//// The core works in relative amounts (1.0 = base). Every number shown here
//// goes through `robots/rules/scale`, so the whole game can be rescaled in one place.

import gleam/bool
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/result
import lustre
import lustre/attribute
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import robots/meta/profile
import robots/run/save
import robots/run/state
import robots_client/common/browser
import robots_client/common/layout
import robots_client/common/styles.{css}
import robots_client/common/ui
import robots_client/menu/model as menu_model
import robots_client/model.{
  type Model, type Msg, Frame, KeyDown, Model, Resized, frame_ms, new_model,
}
import robots_client/screens
import robots_client/update.{update}

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)
  Nil
}

fn init(_: Nil) -> #(Model, Effect(Msg)) {
  let subscriptions =
    effect.from(fn(dispatch) {
      browser.every(frame_ms, fn() { dispatch(Frame(browser.now())) })
      browser.on_keydown(fn(key) { dispatch(KeyDown(key)) })
      browser.on_resize(fn(width) { dispatch(Resized(width)) })
    })
  let profile =
    profile.decode(browser.load_profile()) |> result.unwrap(profile.new())
  let model =
    Model(
      ..new_model(
        state.new(browser.random_seed()),
        profile,
        None,
        layout.for_width(browser.viewport_width()),
        browser.now(),
      ),
      menu: Some(menu_model.new(
        save.decode(browser.load_run()) |> option.from_result,
      )),
    )
  #(model, subscriptions)
}

fn view(model: Model) -> Element(Msg) {
  let screen = screens.current(model)
  let flash = case model.now < model.flash_until {
    True -> model.flash
    False -> ""
  }
  case ui.has_dock(screen) {
    True ->
      html.div([attribute.class("screen docked")], [
        html.style([], css),
        html.pre([], [element.text(header(model))]),
        ..list.append(screen.body, [ui.view_dock(screen.dock, flash)])
      ])
    // A battle in progress: no dock, news under the board.
    False ->
      html.div([attribute.class("screen")], [
        html.style([], css),
        html.pre([], [element.text(header(model))]),
        ..list.append(screen.body, [
          html.pre([attribute.class("banner")], [
            element.text(case flash {
              "" -> ""
              _ -> "! " <> flash
            }),
          ]),
        ])
      ])
  }
}

fn header(model: Model) -> String {
  use <- bool.lazy_guard(model.menu != None, fn() {
    "ROBOTS · "
    <> int.to_string(model.profile.data)
    <> " Data · "
    <> int.to_string(model.profile.runs)
    <> case model.profile.runs {
      1 -> " run played"
      _ -> " runs played"
    }
  })
  use <- bool.lazy_guard(model.hangar != None, fn() {
    "ROBOTS · HANGAR · "
    <> int.to_string(model.profile.data)
    <> " Data · "
    <> int.to_string(model.profile.runs)
    <> case model.profile.runs {
      1 -> " run"
      _ -> " runs"
    }
  })
  "ROBOTS · level "
  <> int.to_string(model.run.level)
  <> " · "
  <> int.to_string(model.run.money)
  <> " scrap · "
  <> int.to_string(list.length(model.run.robots))
  <> " of "
  <> int.to_string(model.run.truck)
  <> " robots in the truck"
}
