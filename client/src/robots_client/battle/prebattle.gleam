//// Before a battle: the Battle tab (the enemy in brief, the battle order,
//// Battle!), then the garage's tabs.

import gleam/int
import gleam/list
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
import robots_client/common/wording.{robot_title}
import robots_client/garage/model.{BattleTab} as _
import robots_client/garage/view.{
  type GarageView, garage_buttons, garage_note, garage_tabs, view_garage,
}
import robots_client/model.{type Msg, BattleMsg, GarageMsg}

pub fn view_prebattle(g: GarageView, order: List(Int)) -> Screen(Msg) {
  let fight = [#("Battle!", BattleMsg(Fight))]
  case g.tab {
    BattleTab ->
      screen(
        [element.map(garage_tabs(g), GarageMsg), view_battle_tab(g, order)],
        "Change your robots in their tabs before the battle.",
        [],
        fight,
      )
    _ -> {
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

/// The enemy in brief, the battle order, and Battle!
fn view_battle_tab(g: GarageView, order: List(Int)) -> Element(Msg) {
  case state.battle(g.run) {
    Error(_) -> text("", "")
    Ok(#(tier, enemy)) -> {
      let reinforcements = case state.foes(g.run) {
        Ok([_, ..rest]) -> rest
        _ -> []
      }
      html.div([], [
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
        ),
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
      ])
    }
  }
}
