//// Which screen the player is on, built from the model: what it shows and
//// its dock. The view draws it; Enter presses its way out.

import gleam/option.{None, Some}
import lustre/element
import robots/run/state
import robots_client/battle/prebattle.{view_prebattle}
import robots_client/battle/view.{view_battle, view_report} as _
import robots_client/common/ui.{type Screen, bare, map_screen}
import robots_client/garage/crash_site.{view_crash_site}
import robots_client/garage/fusion_press.{view_fusion_press}
import robots_client/garage/overclock_bay.{view_overclock_bay}
import robots_client/garage/shop.{view_shop}
import robots_client/garage/view.{view_of} as _
import robots_client/garage/workshop.{view_workshop}
import robots_client/hangar/view.{HangarView, view_hangar} as _
import robots_client/map/over.{view_over}
import robots_client/map/view.{view_map} as _
import robots_client/menu/view.{view_menu} as _
import robots_client/model.{
  type Model, type Msg, BattleMsg, GarageMsg, HangarMsg, MapMsg, MenuMsg,
}

/// The screen for where the player is. A feature's screen sends its own
/// messages, wrapped here.
pub fn current(model: Model) -> Screen(Msg) {
  let garage = view_of(model.run, model.garage, model.scale)
  let combat = model.combat
  case model.menu, model.hangar, combat.report, combat.battle {
    Some(menu), _, _, _ ->
      view_menu(menu, model.profile, model.scale) |> map_screen(MenuMsg)
    _, Some(h), _, _ ->
      HangarView(profile: model.profile, hangar: h, scale: model.scale)
      |> view_hangar
      |> map_screen(HangarMsg)
    _, _, Some(r), _ -> view_report(r, model.scale) |> map_screen(BattleMsg)
    _, _, _, Some(b) ->
      view_battle(b, model.scale, model.now, model.layout)
      |> element.map(BattleMsg)
      |> bare
    None, None, None, None ->
      case model.run.phase {
        state.Over ->
          view_over(model.run, model.journal, model.profile, model.scale)
          |> map_screen(MapMsg)
        state.Fighting(_) -> view_prebattle(garage, combat.order)
        state.Repairing(_) -> view_shop(garage) |> map_screen(GarageMsg)
        state.Upgrading(_) -> view_workshop(garage) |> map_screen(GarageMsg)
        state.Salvaging(_) -> view_crash_site(garage) |> map_screen(GarageMsg)
        state.Overclocking(_) ->
          view_overclock_bay(garage) |> map_screen(GarageMsg)
        state.Fusing(_) -> view_fusion_press(garage) |> map_screen(GarageMsg)
        state.Choosing ->
          view_map(model.run, model.journal, model.scale)
          |> map_screen(MapMsg)
      }
  }
}
