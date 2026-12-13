//// The battle and the report after it.

import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/string
import lustre/element.{type Element}
import lustre/element/html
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
  let board = case layout {
    Wide -> wide.view(scene, s, Play)
    Narrow -> narrow.view(scene, s, Play)
  }
  case b.fallen {
    Some(fall) if now < fall.until ->
      html.div([], [
        text(
          "fallen",
          "✖ "
            <> string.uppercase(fall.robot)
            <> " IS DESTROYED · lost for good, with its parts\n  "
            <> fall.next
            <> " goes in",
        ),
        board,
      ])
    _ -> board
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
  let lost = case r.won, r.lost {
    // A lost battle loses everyone: the line below says so.
    False, _ | _, [] -> []
    True, fallen -> [
      text(
        "fallen",
        string.join(
          list.map(fallen, fn(entry) {
            let #(name, chassis, parts) = entry
            "✖ "
            <> string.uppercase(name)
            <> " WAS DESTROYED · lost for good: the "
            <> chassis
            <> " chassis"
            <> case parts {
              [] -> ""
              _ -> ", " <> string.join(parts, ", ")
            }
          }),
          "\n",
        ),
      ),
    ]
  }
  screen(
    [
      text(
        case r.won {
          True -> "banner big"
          False -> "foe big"
        },
        case r.won, r.lost {
          True, [] -> "VICTORY"
          True, _ -> "VICTORY, AT A COST"
          False, _ -> "DEFEAT"
        }
          <> " against "
          <> r.enemy
          <> " · "
          <> int.to_string(r.seconds)
          <> " s",
      ),
      ..list.append(lost, [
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
      ])
    ],
    case r.won, r.lost {
      True, [] -> "Battle won."
      True, fallen ->
        "Battle won, but "
        <> string.join(list.map(fallen, fn(e) { e.0 }), " and ")
        <> " was destroyed."
      False, _ -> "Battle lost."
    },
    [],
    [#("Continue", Continue)],
  )
}
