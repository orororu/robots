//// Display scale: turns amounts into the numbers players see. Amounts are
//// already whole points, so at the default scale (1) they show as they are.
//// Changing the scale changes nothing about balance.
////
//// Energy is shown on the cost scale; HP and card values on the value scale.

import gleam/float
import gleam/int

pub type Scale {
  Scale(cost: Int, value: Int)
}

pub fn default() -> Scale {
  Scale(cost: 1, value: 1)
}

pub fn cost(scale: Scale, amount: Int) -> Int {
  amount * scale.cost
}

pub fn value(scale: Scale, amount: Int) -> Int {
  amount * scale.value
}

/// Energy flows: rounded *down*, so a bar never claims energy you can't
/// spend yet.
pub fn energy(scale: Scale, amount: Float) -> Int {
  float.truncate(amount *. int.to_float(scale.cost) +. 0.000001)
}
