//// The repair shop: the Buy and Sell tabs, then the garage's tabs (where
//// robots are repaired, modified and assembled).

import gleam/int
import gleam/list
import gleam/option.{None, Some}

import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

import robots/construction/builder
import robots/construction/part
import robots/meta/blueprint
import robots/rules/scale
import robots/run/price
import robots/run/shop
import robots/run/state
import robots_client/common/kinds.{chassis_table, part_table, robot_table}
import robots_client/common/ui.{
  type Screen, Choice, act, act_bad, choice, choice_item, note, screen, text,
}
import robots_client/common/wording.{describe_error, part_stat, robot_title}
import robots_client/garage/model.{
  type Msg, Buy, BuyTab, ClickChassis, ClickForSale, ClickOwnChassis,
  ClickSpare, ForSale, FrontTab, GoTab, Leave, OwnChassis, Picked, RepairAll, RepairOne, SellPicked, SellTab,
  SpareChassis, StockBlueprint, StockPart, StockRobot,
}
import robots_client/garage/view.{
  type GarageView, front, garage_buttons, garage_note, garage_tabs, view_garage,
  view_selected,
}

pub fn view_shop(g: GarageView) -> Screen(Msg) {
  let exits = [#("Leave shop", Leave)]
  let rate =
    int.to_string(price.repair(1) / scale.value(g.scale, 1))
    <> " scrap per HP of repairs"
  case g.tab {
    FrontTab ->
      front(
        g,
        [
          text(
            "",
            "A roadside repair shop. It fixes robots for "
              <> rate
              <> ", sells new parts, used robots and blueprints, and buys your "
              <> "spares for "
              <> "half their price.",
          ),
          ..view_repairs(g)
        ],
        "Repair, buy and sell.",
        [act("Buy", GoTab(BuyTab)), act("Sell", GoTab(SellTab))],
        "Leave shop",
      )
    BuyTab ->
      screen(
        [garage_tabs(g), view_buy(g)],
        "REPAIR SHOP · pick a part or robot to see its cards and buy it · "
          <> rate,
        [],
        exits,
      )
    SellTab ->
      screen(
        [garage_tabs(g), view_sell(g)],
        "SELL · spare parts and chassis, for half their price",
        [],
        exits,
      )
    _ ->
      screen(
        [view_garage(g)],
        garage_note(g) <> " · " <> rate,
        garage_buttons(g),
        exits,
      )
  }
}

/// Everything worn, installed or spare, each with its own Repair button,
/// and a button to repair it all.
fn view_repairs(g: GarageView) -> List(Element(Msg)) {
  let run = g.run
  case state.damaged(run) {
    [] -> [text("", "REPAIRS"), text("dim", "  Everything is as new.")]
    items -> {
      let total = state.repair_all_price(run)
      let all = case total > run.money {
        True ->
          note(
            "foe",
            "Repairing everything costs "
              <> scrap(total)
              <> "; you have "
              <> int.to_string(run.money)
              <> ".",
          )
        False -> act("Repair all · " <> scrap(total), RepairAll)
      }
      [
        text("", "REPAIRS"),
        ..list.map(items, fn(item) {
          let #(target, cost) = item
          html.div([attribute.class("robot")], [
            text("ally", damage_line(g, target)),
            html.div([attribute.class("rowbuttons")], [
              case cost > run.money {
                True -> note("foe", "Repair · " <> scrap(cost))
                False -> act("Repair · " <> scrap(cost), RepairOne(target))
              },
            ]),
          ])
        })
      ]
      |> list.append([html.div([attribute.class("rowbuttons")], [all])])
    }
  }
}

/// "Tinker · Plating · HP 0/20 BROKEN", "Spare chassis · Frame · 5 HP lost".
fn damage_line(g: GarageView, target: state.Repair) -> String {
  let run = g.run
  let part_line = fn(owner, parts: List(part.Component), i) {
    case list.drop(parts, i) {
      [p, ..] -> owner <> " · " <> p.name <> " · " <> part_stat(g.scale, p)
      [] -> owner
    }
  }
  let chassis_line = fn(owner, c: builder.Chassis) {
    owner
    <> " · "
    <> c.name
    <> " chassis · "
    <> int.to_string(scale.value(g.scale, c.wear))
    <> " HP lost"
  }
  case target {
    state.RepairChassis(r) ->
      case list.drop(run.robots, r) {
        [bot, ..] -> chassis_line(bot.name, bot.chassis)
        [] -> ""
      }
    state.RepairPart(r, i) ->
      case list.drop(run.robots, r) {
        [bot, ..] -> part_line(bot.name, bot.parts, i)
        [] -> ""
      }
    state.RepairSpare(i) -> part_line("Spare", run.parts, i)
    state.RepairSpareChassis(i) ->
      case list.drop(run.chassis, i) {
        [c, ..] -> chassis_line("Spare", c)
        [] -> ""
      }
  }
}

/// "Buy · 45 scrap", or why it can't be bought.
fn buy_actions(g: GarageView, cost: Int) -> List(Element(Msg)) {
  case cost > g.run.money {
    True -> [
      note(
        "foe",
        "Costs "
          <> int.to_string(cost)
          <> " scrap; you have "
          <> int.to_string(g.run.money),
      ),
    ]
    False -> [act("Buy · " <> int.to_string(cost) <> " scrap", Buy)]
  }
}

/// What the shop sells: new parts and used robots. Pick one to see its
/// cards; its Buy button opens under it.
pub fn view_buy(g: GarageView) -> Element(Msg) {
  let run = g.run
  let parts = case run.shop.parts {
    [] -> []
    stock -> [
      text("", "PARTS · new"),
      part_table(g.scale, stock, "Price", shop.part_price, fn(i) {
        let selected = g.pick == ForSale(StockPart, i)
        let actions = case list.drop(stock, i) {
          [p, ..] -> buy_actions(g, shop.part_price(p))
          [] -> []
        }
        Choice(selected, ClickForSale(StockPart, i), actions)
      }),
    ]
  }
  let robots = case run.shop.robots {
    [] -> []
    stock -> [
      text("", "ROBOTS · used"),
      ..list.index_map(stock, fn(o, i) {
        let bot = state.Bot(name: o.name, chassis: o.chassis, parts: o.parts)
        let selected = g.pick == ForSale(StockRobot, i)
        let select = choice(selected, ClickForSale(StockRobot, i))
        html.div([attribute.class("robot")], [
          choice_item(
            robot_title(g.scale, bot) <> " · " <> scrap(shop.robot_price(o)),
            "ally",
            Choice(
              selected,
              ClickForSale(StockRobot, i),
              buy_actions(g, shop.robot_price(o)),
            ),
          ),
          robot_table(g.scale, bot, select, fn(_) { select }),
        ])
      })
    ]
  }
  let blueprints = case run.shop.blueprints {
    [] -> []
    stock -> [
      text("", "BLUEPRINTS · to take home, kept even if the run is lost"),
      ..list.index_map(stock, fn(b, i) {
        let price = shop.blueprint_price(b)
        choice_item(
          blueprint.describe(b) <> " · " <> scrap(price),
          "ally",
          Choice(
            g.pick == ForSale(StockBlueprint, i),
            ClickForSale(StockBlueprint, i),
            buy_actions(g, price),
          ),
        )
      })
    ]
  }
  html.div([attribute.class("garage")], [
    html.div([], case list.flatten([parts, robots, blueprints]) {
      [] -> [text("dim", "  sold out")]
      all -> all
    }),
    view_selected(g),
  ])
}

/// Sell spare parts and chassis for half their price, and robots beyond
/// the first (chassis and parts at their spare prices) as long as one that
/// can fight stays. Pick one to see its cards; its Sell button opens under
/// it.
pub fn view_sell(g: GarageView) -> Element(Msg) {
  let run = g.run
  let sell = fn(paid) {
    [act_bad("Sell · +" <> int.to_string(paid) <> " scrap", SellPicked)]
  }
  let parts = case run.parts {
    [] -> []
    spares -> [
      text("", "SPARE PARTS"),
      part_table(g.scale, spares, "Sells for", price.sell, fn(i) {
        Choice(
          g.pick == Picked(None, Some(i)),
          ClickSpare(i),
          case list.drop(spares, i) {
            [p, ..] -> sell(price.sell(p))
            [] -> []
          },
        )
      }),
    ]
  }
  let chassis = case run.chassis {
    [] -> []
    spares -> [
      text("", "SPARE CHASSIS"),
      chassis_table(
        g.scale,
        list.index_map(spares, fn(c, i) { #(i, c) }),
        "Sells for",
        price.sell_chassis,
        fn(i) {
          Choice(
            g.pick == SpareChassis(i),
            ClickChassis(i),
            case list.drop(spares, i) {
              [c, ..] -> sell(price.sell_chassis(c))
              [] -> []
            },
          )
        },
      ),
    ]
  }
  let robots = case run.robots {
    [] | [_] -> []
    bots -> [
      text("", "ROBOTS · with everything installed"),
      ..list.index_map(bots, fn(bot, r) {
        let paid = state.robot_sell_price(bot)
        let selected = g.pick == OwnChassis(r)
        let select = choice(selected, ClickOwnChassis(r))
        let actions = case state.sell_robot(run, r) {
          Ok(_) -> sell(paid)
          Error(e) -> [note("foe", "✗ " <> describe_error(e))]
        }
        html.div([attribute.class("robot")], [
          choice_item(
            robot_title(g.scale, bot) <> " · sells for " <> scrap(paid),
            "ally",
            Choice(selected, ClickOwnChassis(r), actions),
          ),
          robot_table(g.scale, bot, select, fn(_) { select }),
        ])
      })
    ]
  }
  html.div([attribute.class("garage")], [
    html.div([], case list.flatten([parts, chassis, robots]) {
      [] -> [text("dim", "  nothing spare to sell")]
      all -> all
    }),
    view_selected(g),
  ])
}

fn scrap(amount: Int) -> String {
  int.to_string(amount) <> " scrap"
}
