//// A picked row opens its buttons under it, with costs in the labels; an
//// action that can't be done shows why instead of its button.

import fixtures
import gleam/int
import gleam/option.{None, Some}
import gleam/string
import lustre/element
import robots/content/components
import robots/meta/blueprint
import robots/rules/scale
import robots/run/map
import robots/run/price
import robots/run/shop
import robots/run/state.{type Run, Run}
import robots_client/garage/model.{
  type Pick, type Tab, BuyTab, ForSale, Garage, Picked, RobotTab, SellTab,
  SpareChassis, StockBlueprint, StockPart,
}
import robots_client/garage/shop as shop_view
import robots_client/garage/view.{view_of}
import robots_client/garage/workshop

fn shop_page(run: Run, pick: Pick, tab: Tab) -> String {
  let s =
    shop_view.view_shop(view_of(run, Garage(pick:, tab:), scale.default()))
  element.to_string(element.fragment(s.body))
}

fn workshop_page(run: Run, pick: Pick) -> String {
  let g = view_of(run, Garage(pick:, tab: RobotTab(0)), scale.default())
  element.to_string(element.fragment({ workshop.view_workshop(g) }.body))
}

fn first_part_price(run: Run) -> Int {
  let assert [p, ..] = run.shop.parts
  shop.part_price(p)
}

pub fn buy_shows_its_price_test() {
  let run = Run(..fixtures.at(map.RepairShop), money: 1000)
  let page = shop_page(run, ForSale(StockPart, 0), BuyTab)
  assert string.contains(
    page,
    "Buy · " <> int.to_string(first_part_price(run)) <> " scrap",
  )
}

pub fn too_dear_says_why_test() {
  let run = Run(..fixtures.at(map.RepairShop), money: 0)
  let page = shop_page(run, ForSale(StockPart, 0), BuyTab)
  assert !string.contains(page, "Buy · ")
  assert string.contains(
    page,
    "Costs " <> int.to_string(first_part_price(run)) <> " scrap; you have 0",
  )
}

pub fn the_shop_sells_a_blueprint_test() {
  let run = Run(..fixtures.at(map.RepairShop), money: 1000)
  let assert [b] = run.shop.blueprints
  let price = int.to_string(shop.blueprint_price(b))
  let page = shop_page(run, ForSale(StockBlueprint, 0), BuyTab)
  assert string.contains(page, "BLUEPRINTS")
  assert string.contains(page, blueprint.describe(b) <> " · " <> price)
  assert string.contains(page, "Buy · " <> price <> " scrap")
}

pub fn nothing_picked_no_buttons_test() {
  let run = Run(..fixtures.at(map.RepairShop), money: 1000)
  assert !string.contains(shop_page(run, Picked(None, None), BuyTab), "Buy · ")
}

pub fn sell_is_red_with_its_price_test() {
  let laser = components.laser()
  let run = Run(..fixtures.at(map.RepairShop), parts: [laser])
  let page = shop_page(run, Picked(None, Some(0)), SellTab)
  assert string.contains(page, "act bad")
  assert string.contains(
    page,
    "Sell · +" <> int.to_string(price.sell(laser)) <> " scrap",
  )
}

pub fn installed_part_can_be_removed_and_upgraded_test() {
  // The starter's parts: Laser, Buckler, Big plasma cell, Plating, Plating.
  let page =
    workshop_page(fixtures.at(map.Workshop), Picked(Some(#(0, 3)), None))
  assert string.contains(page, "Remove part")
  assert string.contains(page, "Upgrade")
}

pub fn the_only_weapon_cannot_be_removed_test() {
  let page =
    workshop_page(fixtures.at(map.Workshop), Picked(Some(#(0, 0)), None))
  assert !string.contains(page, "Remove part")
  assert string.contains(page, "✗ Tinker: At least one weapon is required")
  assert string.contains(page, "Upgrade")
}

pub fn a_spare_can_be_installed_test() {
  let run = Run(..fixtures.at(map.Workshop), parts: [components.buckler()])
  assert string.contains(
    workshop_page(run, Picked(None, Some(0))),
    "Install on Tinker",
  )
}

pub fn a_rebuild_that_fails_shows_only_why_test() {
  // The starter's parts on a Scout: no weapon fits.
  let run = Run(..fixtures.at(map.Workshop), chassis: [components.scout()])
  let page = workshop_page(run, SpareChassis(0))
  assert !string.contains(page, "Rebuild Tinker on it")
  assert string.contains(page, "✗ ")
}
