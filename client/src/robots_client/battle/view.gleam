//// The battle and the report after it.

import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import lustre/element.{type Element}
import robots/meta/blueprint
import robots/rules/scale.{type Scale}
import robots_client/battle/board/narrow
import robots_client/battle/board/wide
import robots_client/battle/model.{
  type Battle, type Msg, type Report, Continue, Play,
}
import robots_client/battle/scene
import robots_client/common/layout.{type Layout, Narrow, Wide}
import robots_client/common/ui.{type Screen, screen, text}
import robots_client/common/wording.{bar, part_line}

/// The battle, laid out for the screen: both boards draw the same scene.
pub fn view_battle(
  b: Battle,
  s: Scale,
  now: Int,
  layout: Layout,
) -> Element(Msg) {
  let scene = scene.of(b.game, s, now)
  case layout {
    Wide -> wide.view(scene, s, Play)
    Narrow -> narrow.view(scene, s, Play)
  }
}

pub fn view_report(r: Report, s: Scale) -> Screen(Msg) {
  let hp = fn(x) { int.to_string(scale.value(s, x)) }
  let robots =
    list.map(r.robots, fn(entry) {
      let #(name, before, after, max) = entry
      "  "
      <> string.pad_end(name, 12, " ")
      <> bar(after, max, 20)
      <> " "
      <> hp(before)
      <> " → "
      <> case after >. 0.0 {
        True -> hp(after) <> "/" <> hp(max)
        False -> "DESTROYED (lost with its parts)"
      }
    })
  let loot =
    list.map(r.reward.parts, fn(p) { "  + " <> part_line(s, p) })
    |> list.append(case r.reward.chassis {
      Some(c) -> ["  + " <> c.name <> " chassis"]
      None -> []
    })
    |> list.append(case r.reward.blueprint {
      Some(b) -> [
        "  + Blueprint: "
        <> blueprint.describe(b)
        <> " (research it in the hangar after the run)",
      ]
      None -> []
    })
  screen(
    [
      text(
        case r.won {
          True -> "banner big"
          False -> "foe big"
        },
        case r.won {
          True -> "VICTORY"
          False -> "DEFEAT"
        }
          <> " against "
          <> r.enemy
          <> " · "
          <> int.to_string(r.seconds)
          <> " s",
      ),
      text(
        "ally",
        "YOUR ROBOTS (HP before → after)\n" <> string.join(robots, "\n"),
      ),
      text(
        "foe",
        "ENEMY  "
          <> bar(r.enemy_hp, r.enemy_max_hp, 20)
          <> " "
          <> hp(r.enemy_hp)
          <> "/"
          <> hp(r.enemy_max_hp),
      ),
      case r.won {
        True ->
          text(
            "",
            "REWARD: +"
              <> int.to_string(r.reward.money)
              <> " scrap\n"
              <> string.join(loot, "\n")
              <> case r.level_after > r.level_before {
              True ->
                "\n\nThe boss is beaten! On to level "
                <> int.to_string(r.level_after)
                <> "."
              False -> ""
            },
          )
        False -> text("foe", "Every robot is gone. The run is over.")
      },
    ],
    case r.won {
      True -> "Battle won."
      False -> "Battle lost."
    },
    [],
    [#("Continue", Continue)],
  )
}
