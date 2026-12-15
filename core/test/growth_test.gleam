//// Growing cards (drones, a Compress) gain a whole point at a time.

import gleam/list
import robots/content/cards
import robots/rules/table

pub fn growth_comes_a_whole_point_at_a_time_test() {
  // A Compress grows 1.1 points a second: after 2.5 s it has 2 more.
  let start = table.placed(cards.compress(), 0)
  assert table.value_at(start, 2500) == cards.compress().value + 2
}

pub fn settling_often_never_slows_growth_test() {
  // Settled every 50 ms for 10 s, it has grown as much as left alone.
  let start = table.placed(cards.compress(), 0)
  let settled =
    list.fold(list.repeat(Nil, 200), #(start, 0), fn(acc, _) {
      let #(slot, now) = acc
      #(table.settle(slot, now + 50), now + 50)
    }).0
  assert table.value_at(settled, 10_000) == table.value_at(start, 10_000)
}
