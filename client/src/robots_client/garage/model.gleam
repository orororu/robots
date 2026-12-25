//// The run's garage (and the shop's Buy and Sell tabs): what's selected, the open
//// tab, and their messages.

import gleam/list
import gleam/option.{type Option, None, Some}
import robots/run/state.{type Run}

/// The garage's state during a run: what's selected and the open tab.
pub type Garage {
  Garage(pick: Pick, tab: Tab)
}

pub fn new_garage() -> Garage {
  Garage(pick: no_pick, tab: FrontTab)
}

/// What's selected in the garage; the selected parts' cards are shown.
pub type Pick {
  /// An installed part (robot, part) and/or a spare part. With one, it can
  /// be removed or installed; with both, swapped.
  Picked(installed: Option(#(Int, Int)), spare: Option(Int))
  /// A spare chassis and the spare parts chosen for a new robot; `last` is
  /// the spare clicked last, whose cards are shown.
  Draft(chassis: Int, parts: List(Int), last: Option(Int))
  /// The chassis of robot `robot` (to see its cards, or repair it).
  OwnChassis(robot: Int)
  /// Something a shop sells.
  ForSale(item: Stock, index: Int)
  /// A spare chassis, to rebuild the open tab's robot on.
  SpareChassis(index: Int)
}

/// The tabs over the garage: Battle (before a battle) or the place's own
/// tab (anywhere else), Buy and Sell (at a repair shop), a room per robot,
/// and one to assemble a new robot.
pub type Tab {
  /// Before a battle: the enemy, the battle order, and Battle!
  BattleTab
  /// At a shop, workshop, crash site, Overclock bay or Fusion press: what
  /// the place is and what happened there. A new stop opens on it.
  FrontTab
  /// At a shop: what it sells.
  BuyTab
  /// At a shop: sell spare parts and chassis, and extra robots.
  SellTab
  RobotTab(robot: Int)
  NewRobotTab
}

/// The kinds of things a shop sells.
pub type Stock {
  StockPart
  StockRobot
  StockBlueprint
}

pub const no_pick = Picked(None, None)

/// The garage's and the shop's messages.
pub type Msg {
  GoTab(Tab)
  ClickInstalled(robot: Int, part: Int)
  ClickSpare(part: Int)
  ClickChassis(chassis: Int)
  ClickOwnChassis(robot: Int)
  ClickForSale(item: Stock, index: Int)
  Cancel
  Install(robot: Int)
  Swap
  Remove
  Assemble
  /// Rebuild the open tab's robot on the selected spare chassis.
  Rebuild
  // Repair shop
  /// Repair one worn chassis or part (from the shop's list).
  RepairOne(target: state.Repair)
  /// Repair everything worn.
  RepairAll
  SellPicked
  Buy
  // Workshop
  UpgradePicked
  // Overclock bay: gamble the selected component.
  OverclockPicked
  // Fusion press
  Fuse(fusion: state.Fusion)
  /// Leave the shop, workshop, crash site, Overclock bay or Fusion press.
  Leave
}

/// The one component selected, to upgrade at a workshop.
pub fn upgrade_target(pick: Pick) -> Option(state.Target) {
  case pick {
    Picked(Some(#(robot, p)), None) -> Some(state.Installed(robot, p))
    Picked(None, Some(spare)) -> Some(state.Spare(spare))
    _ -> None
  }
}

pub fn at_battle(run: Run) -> Bool {
  case run.phase {
    state.Fighting(_) -> True
    _ -> False
  }
}

pub fn at_shop(run: Run) -> Bool {
  case run.phase {
    state.Repairing(_) -> True
    _ -> False
  }
}

/// At a stop that isn't a battle: a shop, workshop, crash site, Overclock
/// bay or Fusion press.
pub fn at_place(run: Run) -> Bool {
  case run.phase {
    state.Repairing(_)
    | state.Upgrading(_)
    | state.Salvaging(_)
    | state.Overclocking(_)
    | state.Fusing(_)
    | state.Done(_) -> True
    state.Choosing | state.Fighting(_) | state.Over -> False
  }
}

/// The open tab, made valid: Battle only before a battle, the place's
/// own tab only at a place, Buy and Sell only at a shop, a robot that's
/// still there (else the first, or New robot when there's none), New robot
/// only when one can be assembled (`can_assemble`). The front
/// tabs (Battle, the place's) stand for each other, so a new node opens on
/// its front tab.
pub fn current_tab(run: Run, tab: Tab) -> Tab {
  let robots = list.length(run.robots)
  let first = case robots {
    0 -> NewRobotTab
    _ -> RobotTab(0)
  }
  let front = case at_battle(run), at_place(run) {
    True, _ -> BattleTab
    _, True -> FrontTab
    _, _ -> first
  }
  case tab {
    BattleTab | FrontTab -> front
    BuyTab | SellTab ->
      case at_shop(run) {
        True -> tab
        False -> front
      }
    RobotTab(r) if r >= 0 && r < robots -> tab
    RobotTab(_) -> first
    NewRobotTab ->
      case can_assemble(run) {
        True -> NewRobotTab
        False -> first
      }
  }
}

/// Whether a new robot could be assembled: a spare chassis, and room in
/// the truck.
pub fn can_assemble(run: Run) -> Bool {
  run.chassis != [] && state.room_in_truck(run)
}
