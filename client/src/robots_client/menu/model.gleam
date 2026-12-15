//// The start menu: the run saved in the browser, which it can continue.

import gleam/option.{type Option}
import robots/run/state.{type Run}

pub type Menu {
  /// `resetting`: asking whether to erase everything.
  Menu(saved: Option(Run), resetting: Bool)
}

pub fn new(saved: Option(Run)) -> Menu {
  Menu(saved:, resetting: False)
}

pub type Msg {
  /// Continue the saved run.
  ContinueRun
  /// Start a new run in the hangar; a saved run is abandoned.
  NewGame
  /// Ask whether to erase the profile and the saved run.
  AskReset
  CancelReset
  /// Erase everything: a new player in the hangar.
  ResetGame
}
