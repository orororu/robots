//// The shop's Sell tab sells extra robots, as long as one that can fight
//// stays.

import fixtures
import gleam/string
import lustre/element
import robots/content/components
import robots/rules/scale
import robots/run/map
import robots/run/state.{Run}
import robots_client/garage/model.{Garage, OwnChassis, SellTab, no_pick}
import robots_client/garage/shop.{view_sell}
import robots_client/garage/view.{view_of}

fn sell_page(run: state.Run, pick: model.Pick) -> String {
  element.to_string(
    view_sell(view_of(run, Garage(pick:, tab: SellTab), scale.default())),
  )
}

pub fn the_sell_tab_sells_extra_robots_but_keeps_a_fighter_test() {
  let run = fixtures.at(map.RepairShop)
  let assert [tinker] = run.robots
  // The only robot isn't for sale.
  assert !string.contains(sell_page(run, no_pick), "ROBOTS")
  let spare = state.Bot("Spare", tinker.chassis, [components.plating()])
  let two = Run(..run, robots: [tinker, spare])
  assert string.contains(sell_page(two, no_pick), "ROBOTS")
  // The spare robot sells; the Tinker, the only one that can fight, doesn't.
  assert string.contains(sell_page(two, OwnChassis(1)), "Sell · +")
  let page = sell_page(two, OwnChassis(0))
  assert !string.contains(page, "Sell · +")
  assert string.contains(page, "✗")
}
