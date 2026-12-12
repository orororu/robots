//// How much room the screen has: views that need a different arrangement on
//// a phone pick it from this, not from the width itself.

pub type Layout {
  /// A desktop or tablet: room for full cards side by side.
  Wide
  /// A phone held upright: everything must fit one narrow column.
  Narrow
}

/// Narrower than this (CSS pixels) is a phone.
const narrow_below = 700

pub fn for_width(width: Int) -> Layout {
  case width < narrow_below {
    True -> Narrow
    False -> Wide
  }
}
