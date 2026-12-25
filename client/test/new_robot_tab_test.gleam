//// The + New robot tab shows only when a robot could be added: a spare
//// chassis, and room in the truck.

import fixtures
import gleam/option.{None}
import gleam/string
import lustre/element
import robots/content/components
import robots/meta/blueprint.{ChassisBlueprint}
import robots/meta/profile.{Profile}
import robots/rules/scale
import robots/run/map
import robots/run/state.{Run}
import robots_client/garage/model.{Garage, NewRobotTab, Picked, current_tab}
import robots_client/garage/view.{garage_tabs, view_of}
import robots_client/hangar/model.{hangar_for} as _
import robots_client/hangar/view.{HangarView, hangar_tabs} as _

fn garage_page(run: state.Run) -> String {
  let g =
    view_of(
      run,
      Garage(pick: Picked(None, None), tab: NewRobotTab),
      scale.default(),
    )
  element.to_string(garage_tabs(g))
}

pub fn the_garage_offers_a_new_robot_only_when_it_could_be_built_test() {
  let run = fixtures.at(map.Workshop)
  // No spare chassis.
  assert !string.contains(garage_page(run), "New robot")
  assert current_tab(run, NewRobotTab) != NewRobotTab
  // A spare chassis and room in the truck.
  let spare = Run(..run, chassis: [components.scout()])
  assert string.contains(garage_page(spare), "New robot")
  assert current_tab(spare, NewRobotTab) == NewRobotTab
  // The truck is full.
  let assert [tinker] = run.robots
  let full = Run(..spare, robots: [tinker, tinker])
  assert !string.contains(garage_page(full), "New robot")
}

fn hangar_page(p: profile.Profile) -> String {
  element.to_string(
    hangar_tabs(HangarView(
      profile: p,
      hangar: hangar_for(p),
      scale: scale.default(),
    )),
  )
}

pub fn the_hangar_offers_a_new_robot_only_when_it_could_be_designed_test() {
  let p = profile.new()
  // The Tinker uses the only chassis.
  assert !string.contains(hangar_page(p), "New robot")
  let p = Profile(..p, researched: [ChassisBlueprint("Scout"), ..p.researched])
  assert string.contains(hangar_page(p), "New robot")
  // The truck is full.
  assert !string.contains(hangar_page(Profile(..p, truck: 1)), "New robot")
}
