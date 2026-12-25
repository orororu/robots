//// Before a battle: the Battle tab (the enemy in brief, the battle order,
//// Battle!), then the garage's tabs. An ambush (a battle hidden as "?"
//// on the map) gives no time for any of that: one screen, the enemy and
//// the robots as they stand, and Battle!

import gleam/int
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

import robots/content/enemies
import robots/rules/scale
import robots/run/map
import robots/run/state
import robots_client/battle/model.{Fight, First} as _
import robots_client/common/kinds.{robot_summary}
import robots_client/common/ui.{
  type Screen, Dock, Screen, button, map_screen, screen, text,
}
import robots_client/common/wording.{bot_line, robot_title}
import robots_client/garage/model.{BattleTab} as _
import robots_client/garage/view.{
  type GarageView, garage_buttons, garage_note, garage_tabs, view_garage,
}
import robots_client/model.{type Msg, BattleMsg, GarageMsg}

pub fn view_prebattle(g: GarageView, order: List(Int)) -> Screen(Msg) {
  let fight = [#("Battle!", BattleMsg(Fight))]
  case ambush(g.run), g.tab {
    True, _ ->
      screen(
        [view_ambush(g, order)],
        "Ambushed: no time to change or reorder your robots. Beat it for an extra part and a chance at a blueprint.",
        [],
        fight,
      )
    False, BattleTab ->
      screen(
        [element.map(garage_tabs(g), GarageMsg), view_battle_tab(g, order)],
        "Change your robots in their tabs before the battle.",
        [],
        fight,
      )
    False, _ -> {
      let garage =
        screen([view_garage(g)], garage_note(g), garage_buttons(g), [])
        |> map_screen(GarageMsg)
      Screen(..garage, dock: Dock(..garage.dock, exits: fight))
    }
  }
}

/// "Acid knight (Frame, 60 HP)\n  Dissolves your shields..."
fn foe_line(g: GarageView, enemy: enemies.Enemy) -> String {
  let foe = enemies.robot(enemy)
  enemy.name
  <> " ("
  <> enemy.chassis.name
  <> ", "
  <> int.to_string(scale.value(g.scale, foe.hp))
  <> " HP)\n  "
  <> enemy.description
}

/// Whether the run stands at a battle that was a "?" on the map.
pub fn ambush(run: state.Run) -> Bool {
  case option.to_result(run.at, Nil) |> result.try(map.node(run.map, _)) {
    Ok(map.Node(hidden: True, event: map.Battle(..), ..)) -> True
    _ -> False
  }
}

/// The enemy, and every robot in the order it will fight, nothing to click.
fn view_ambush(g: GarageView, order: List(Int)) -> Element(Msg) {
  html.div([attribute.class("front")], [
    text("banner big", "AMBUSH!"),
    text(
      "",
      "The \"?\" on the map was an ambush. They're on you before you can "
        <> "touch a wrench: your robots fight as they are, in the order they stand.",
    ),
    view_foes(g),
    text("", "YOUR ROBOTS · in battle order"),
    html.div(
      [attribute.class("table")],
      list.index_map(order, fn(i, n) {
        let assert [bot, ..] = list.drop(g.run.robots, i)
        html.div([attribute.class("robot")], [
          text(
            "ally",
            int.to_string(n + 1) <> ". " <> robot_title(g.scale, bot),
          ),
          robot_summary(g.scale, bot),
        ])
      }),
    ),
    view_bench(g, order),
  ])
}

/// The robots sitting the battle out (no weapon or battery yet).
fn view_bench(g: GarageView, order: List(Int)) -> Element(Msg) {
  let benched =
    g.run.robots
    |> list.index_map(fn(bot, i) { #(i, bot) })
    |> list.filter(fn(t) { !list.contains(order, t.0) })
  case benched {
    [] -> element.none()
    _ ->
      html.div([attribute.class("table")], [
        text("", "SITTING IT OUT"),
        ..list.map(benched, fn(t) { text("dim", bot_line(g.scale, t.1)) })
      ])
  }
}

/// The enemy in brief, and its reinforcements.
fn view_foes(g: GarageView) -> Element(Msg) {
  case state.battle(g.run) {
    Error(_) -> element.none()
    Ok(#(tier, enemy)) -> {
      let reinforcements = case state.foes(g.run) {
        Ok([_, ..rest]) -> rest
        _ -> []
      }
      text(
        "foe",
        string.uppercase(map.tier_name(tier))
          <> ": "
          <> foe_line(g, enemy)
          <> case reinforcements {
          [] -> ""
          _ ->
            "\n\nREINFORCEMENT · comes in when it's destroyed; your robot fights on with the HP it has left:\n"
            <> string.join(list.map(reinforcements, foe_line(g, _)), "\n")
        },
      )
    }
  }
}

/// The enemy in brief, the battle order, and Battle!
fn view_battle_tab(g: GarageView, order: List(Int)) -> Element(Msg) {
  case state.battle(g.run) {
    Error(_) -> text("", "")
    Ok(_) -> {
      html.div([], [
        view_foes(g),
        text("", "YOUR ROBOTS · in battle order; click one to send it in first"),
        html.div(
          [attribute.class("table")],
          list.index_map(order, fn(i, n) {
            let assert [bot, ..] = list.drop(g.run.robots, i)
            html.div([attribute.class("robot")], [
              button(
                int.to_string(n + 1) <> ". " <> robot_title(g.scale, bot),
                BattleMsg(First(i)),
              ),
              robot_summary(g.scale, bot),
            ])
          }),
        ),
        view_bench(g, order),
      ])
    }
  }
}
