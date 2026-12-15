//// The marks under a card on the table, shared by both boards: what it
//// would hit if played now.

import gleam/list
import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html
import robots_client/battle/scene.{type Aims}

/// A card with its aim under it: a small square for the robots (red: it
/// hits the foe's robot, green: your own, i.e. a Malfunction; gray:
/// neither), then one dot per table slot (red: it hits the foe's card there,
/// green: yours, half and half if both, gray: neither; a hollow ring: one of
/// the ringed cards is picked at random). A drone launch (or energy) is
/// spelled out after the dots. `class` sizes the whole ("noted", "noted mini").
pub fn aimed(card: Element(msg), aims: Aims, class: String) -> Element(msg) {
  let dots =
    list.map(aims.slots, fn(dot) {
      let class = case dot.foe, dot.own {
        True, True -> "aimdot both"
        True, False -> "aimdot enemy"
        False, True -> "aimdot own"
        False, False -> "aimdot"
      }
      let class = case dot.random {
        True -> class <> " random"
        False -> class
      }
      html.span([attribute.class(class)], [])
    })
  let robot_class = case aims.foe_robot, aims.own_robot {
    True, _ -> "aimbot enemy"
    _, True -> "aimbot own"
    _, _ -> "aimbot"
  }
  let label = case aims.launch, aims.energy {
    True, _ -> "drone"
    _, True -> "energy"
    _, _ -> ""
  }
  html.div([attribute.class(class)], [
    card,
    html.div([attribute.class("aims")], [
      html.span([attribute.class(robot_class)], []),
      html.span([attribute.class("aimdots")], dots),
      html.span([attribute.class("aimlabel")], [element.text(label)]),
    ]),
  ])
}
