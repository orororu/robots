//// Arithmetic for relative amounts (HP, card values).
////
//// Floats drift: 1.0 - 0.7 - 0.3 is 5.5e-17, not 0. Anything this small is
//// treated as exactly zero, so a robot "at 0 HP" really is destroyed and a
//// card "at value 0" really does nothing.

import gleam/float
import gleam/int

const epsilon = 0.000001

/// Amounts come in whole points: 0.1 is one point, shown as 1 at the
/// default scale. Every amount made by multiplying or over time is snapped
/// to points, so what's shown is exactly what the rules use (a hit shown as
/// 16 on a robot shown with 16 HP always destroys it).
const points = 10.0

/// The nearest whole point.
pub fn snap(a: Float) -> Float {
  int.to_float(float.round(a *. points)) /. points
}

/// The whole point at or below (growth counts only finished points).
pub fn snap_down(a: Float) -> Float {
  int.to_float(float.truncate(a *. points +. epsilon)) /. points
}

/// `a - b`, never below zero.
pub fn subtract(a: Float, b: Float) -> Float {
  let result = a -. b
  case result <. epsilon {
    True -> 0.0
    False -> result
  }
}

/// `a >= b`, forgiving float drift (energy 1.1999999 can pay a cost of 1.2).
pub fn at_least(a: Float, b: Float) -> Bool {
  a +. epsilon >=. b
}

pub fn is_zero(a: Float) -> Bool {
  float.absolute_value(a) <. epsilon
}
