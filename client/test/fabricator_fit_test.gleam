//// The fabricator refuses a design that doesn't fit its chassis: too
//// heavy, or a weapon its mounts can't take.

import gleam/list
import gleam/option.{None, Some}
import gleam/string
import lustre/element
import robots/content/components
import robots/meta/blueprint.{PartBlueprint}
import robots/meta/profile.{Profile}
import robots/rules/scale
import robots_client/hangar/model.{
  AddPart, Hangar, PickGarage, Room, hangar_for, spare_parts,
}
import robots_client/hangar/update.{Changed, Refused}
import robots_client/hangar/view.{HangarView, design_room}

fn picked(p: profile.Profile, name: String) -> model.Hangar {
  let h = hangar_for(p)
  let assert Ok(#(_, j)) =
    spare_parts(p, h.designs)
    |> list.index_map(fn(c, j) { #(c.name, j) })
    |> list.find(fn(x) { x.0 == name })
  Hangar(..h, screen: Room(0), pick: PickGarage(None, Some(j)))
}

fn page(p: profile.Profile, h: model.Hangar) -> String {
  element.to_string(
    design_room(HangarView(profile: p, hangar: h, scale: scale.default())),
  )
}

pub fn the_fabricator_wont_mount_a_weapon_too_heavy_for_the_chassis_test() {
  let p =
    Profile(..profile.new(), researched: [
      PartBlueprint(components.cannon()),
      PartBlueprint(components.plating()),
      ..profile.new().researched
    ])
  // A Cannon is too heavy for the Tinker's Frame: no Install button, and
  // the change is refused.
  let h = picked(p, "Cannon")
  assert !string.contains(page(p, h), "Install on")
  assert string.contains(page(p, h), "✗")
  let assert Refused(_) = update.update(h, p, AddPart, 1)
  // A Plating fits.
  let h = picked(p, "Plating")
  assert string.contains(page(p, h), "Install on")
  let assert Changed(..) = update.update(h, p, AddPart, 1)
}
