//// Every stop that isn't a battle opens on its own front tab: the place's
//// name, what it does, what happened there, and a way into the garage.
//// Each runs on both layouts.

import fixtures
import gleam/int
import gleam/list
import gleam/option.{Some}
import gleam/string
import lustre/element
import robots/content/components
import robots/run/map
import robots/run/state.{Run}
import robots_client/common/layout
import robots_client/common/ui
import robots_client/garage/model.{Leave} as garage
import robots_client/model.{GarageMsg}
import robots_client/screens
import robots_client/update

/// The text of the screen a new run sees on walking into `event`.
fn arrive(event: map.Event, check: fn(String, ui.Screen(_)) -> Nil) -> Nil {
  use layout <- list.each(fixtures.layouts)
  let s = screens.current(fixtures.model_in(fixtures.at(event), layout))
  let page = element.to_string(element.fragment(s.body))
  check(page, s)
}

/// The tab named `name` is open.
fn open_tab(page: String, name: String) -> Bool {
  string.contains(page, "tab active\">" <> name <> "<")
}

pub fn the_crash_site_says_what_was_found_test() {
  let event =
    map.CrashSite(
      parts: [components.laser()],
      chassis: Some(components.scout()),
      money: 17,
    )
  use page, s <- arrive(event)
  assert open_tab(page, "Crash site")
  assert string.contains(page, "CRASH SITE")
  assert string.contains(page, "A wrecked robot lies off the road")
  assert string.contains(page, "+ 17 scrap")
  assert string.contains(page, "+ Laser")
  assert string.contains(page, "+ a Scout chassis")
  assert ui.exit(s) == Ok(GarageMsg(Leave))
  assert string.contains(
    element.to_string(ui.view_dock(s.dock, "")),
    "Fit the parts",
  )
}

pub fn the_workshop_says_what_it_does_test() {
  use page, s <- arrive(map.Workshop)
  assert open_tab(page, "Workshop")
  assert string.contains(page, "Upgrade one component")
  assert ui.exit(s) == Ok(GarageMsg(Leave))
  assert list.length(s.dock.buttons) == 1
}

pub fn the_overclock_bay_tells_the_odds_test() {
  use page, _ <- arrive(map.OverclockBay)
  assert open_tab(page, "Overclock bay")
  assert string.contains(page, "% of the time every card on it gets better")
}

pub fn the_fusion_press_shows_its_presses_test() {
  use page, _ <- arrive(map.FusionPress)
  assert open_tab(page, "Fusion press")
  assert string.contains(page, "fuses two copies of a part")
  // The starter has two Platings.
  assert string.contains(page, "Press the spare")
    || string.contains(page, "nothing to press")
}

pub fn the_repair_shop_offers_repairs_test() {
  use page, s <- arrive(map.RepairShop)
  assert open_tab(page, "Repair shop")
  assert string.contains(page, "A roadside repair shop")
  assert string.contains(page, "YOUR ROBOTS")
  assert string.contains(page, "as new")
  assert ui.exit(s) == Ok(GarageMsg(Leave))
}

pub fn a_worn_robot_can_be_repaired_from_the_front_test() {
  let run = fixtures.with_wreck(fixtures.at(map.RepairShop))
  let run = Run(..run, money: 10_000)
  let assert [wreck, ..] = run.robots
  let page =
    element.to_string(element.fragment(
      screens.current(fixtures.model(run)).body,
    ))
  assert string.contains(
    page,
    "Repair all of Wreck · "
      <> int.to_string(state.repair_price(wreck))
      <> " scrap",
  )
}

pub fn the_garage_button_opens_the_first_robot_test() {
  use _, s <- arrive(map.Workshop)
  let assert [button] = s.dock.buttons
  assert string.contains(element.to_string(button), "Choose a component")
}

/// The page and screen after `msgs`, sent in order through the app's
/// update, starting at `event`.
fn after(
  event: map.Event,
  msgs: List(model.Msg),
  layout: layout.Layout,
) -> #(String, ui.Screen(model.Msg)) {
  let m =
    list.fold(msgs, fixtures.model_in(fixtures.at(event), layout), fn(m, msg) {
      update.update(m, msg).0
    })
  let s = screens.current(m)
  #(element.to_string(element.fragment(s.body)), s)
}

pub fn after_an_upgrade_the_workshop_shows_it_test() {
  use layout <- list.each(fixtures.layouts)
  // The starter's armor: Plating, which can always get better.
  let #(page, s) =
    after(
      map.Workshop,
      [
        model.GarageMsg(garage.GoTab(garage.RobotTab(0))),
        model.GarageMsg(garage.ClickInstalled(0, 3)),
        model.GarageMsg(garage.UpgradePicked),
      ],
      layout,
    )
  assert open_tab(page, "Workshop")
  assert string.contains(page, "Upgraded Plating")
  assert ui.exit(s) == Ok(GarageMsg(Leave))
  assert list.map(s.dock.exits, fn(e) { e.0 }) == ["Leave"]
}

pub fn leaving_goes_to_the_map_test() {
  use layout <- list.each(fixtures.layouts)
  let #(page, _) =
    after(
      map.Workshop,
      [
        model.GarageMsg(garage.GoTab(garage.RobotTab(0))),
        model.GarageMsg(garage.ClickInstalled(0, 3)),
        model.GarageMsg(garage.UpgradePicked),
        model.KeyDown("Enter"),
      ],
      layout,
    )
  assert string.contains(page, "WHERE NEXT")
}

pub fn the_map_shows_only_the_map_test() {
  use layout <- list.each(fixtures.layouts)
  let #(page, _) =
    after(
      map.Workshop,
      [
        model.GarageMsg(garage.GoTab(garage.RobotTab(0))),
        model.GarageMsg(garage.ClickInstalled(0, 3)),
        model.GarageMsg(garage.UpgradePicked),
        model.KeyDown("Enter"),
      ],
      layout,
    )
  assert !string.contains(page, "YOUR ROBOTS")
  assert !string.contains(page, "Upgraded")
  assert !string.contains(page, "Tinker")
}

pub fn the_battle_tab_shows_the_robots_test() {
  use layout <- list.each(fixtures.layouts)
  let page =
    element.to_string(element.fragment(
      screens.current(fixtures.model_in(fixtures.at_battle(), layout)).body,
    ))
  assert string.contains(page, "YOUR ROBOTS")
  // The robot's own table: its chassis and parts.
  assert string.contains(page, "CHASSIS")
  assert string.contains(page, "Big capacitor")
}
