//// A built robot, ready for a match. Robots are normally made with
//// `robots/construction/builder.build`, which checks weight, weapon mounts and batteries;
//// `new` skips those checks (useful in tests).

import gleam/int
import gleam/list
import robots/construction/part.{type Component}
import robots/rules/amount
import robots/rules/card.{type Card}

/// `hp`, `max_hp` and `energy_cap` are whole points, like card values and
/// costs.
pub type Robot {
  Robot(
    name: String,
    chassis: String,
    max_hp: Int,
    hp: Int,
    energy_cap: Int,
    components: List(Component),
  )
}

pub fn new(
  name: String,
  chassis chassis: String,
  max_hp max_hp: Int,
  energy_cap energy_cap: Int,
  components components: List(Component),
) -> Robot {
  Robot(name:, chassis:, max_hp:, hp: max_hp, energy_cap:, components:)
}

/// Every card from every part, with modifiers applied.
pub fn deck(robot: Robot) -> List(Card) {
  list.flat_map(robot.components, part.cards)
}

pub fn take_damage(robot: Robot, damage: Int) -> Robot {
  Robot(..robot, hp: amount.subtract(robot.hp, damage))
}

/// Restore HP, never above max HP.
pub fn repair(robot: Robot, hp: Int) -> Robot {
  Robot(..robot, hp: int.min(robot.max_hp, robot.hp + hp))
}

pub fn is_destroyed(robot: Robot) -> Bool {
  robot.hp <= 0
}
