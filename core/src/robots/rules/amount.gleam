//// Amounts (HP, card values and costs, battery capacity) are whole points:
//// `Int`s, the numbers players see. Adding, subtracting and multiplying by
//// a count keep them whole; only a fraction (an attribute's ×1.2, the
//// defence floor) rounds, here, once.
////
//// Energy is the one amount that flows: a `Float` that fills over time.

import gleam/float
import gleam/int

const epsilon = 0.000001

/// `a - b`, never below zero.
pub fn subtract(a: Int, b: Int) -> Int {
  int.max(0, a - b)
}

/// `a` times a fraction, to the nearest whole point.
pub fn times(a: Int, factor: Float) -> Int {
  float.round(int.to_float(a) *. factor)
}

/// Energy `available` can pay `cost`, forgiving float drift (energy
/// 11.9999999 pays for 12).
pub fn affords(available: Float, cost: Int) -> Bool {
  available +. epsilon >=. int.to_float(cost)
}

/// `a >= b` for floats (weights), forgiving float drift.
pub fn at_least(a: Float, b: Float) -> Bool {
  a +. epsilon >=. b
}
