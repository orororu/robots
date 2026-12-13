//// The repair shop: the Buy and Sell tabs, then the garage's tabs (where
//// robots are repaired, modified and assembled).

import gleam/int
import gleam/list
import gleam/option.{None, Some}

import lustre/attribute
import lustre/element.{type Element}
import lustre/element/html

import robots/rules/scale
import robots/run/price
import robots/run/shop
import robots/run/state
import robots_client/common/kinds.{chassis_table, part_table, robot_table}
import robots_client/common/ui.{
  type Screen, Choice, act, act_bad, choice, choice_item, note, screen, text,
}
import robots_client/common/wording.{robot_title}
import robots_client/garage/model.{
  type Msg, Buy, BuyTab, ClickChassis, ClickForSale, ClickSpare, ForSale,
  FrontTab, GoTab, Leave, Picked, Repair, SellPicked, SellTab, SpareChassis,
  StockPart, StockRobot,
}
import robots_client/garage/view.{
  type GarageView, front, garage_buttons, garage_note, garage_tabs, view_garage,
  view_selected,
}

pub fn view_shop(g: GarageView) -> Screen(Msg) {
  let exits = [#("Leave shop", Leave)]
  let rate =
    int.to_string(price.repair(1.0) / scale.value(g.scale, 1.0))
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
              <> ", sells new parts and used robots, and buys your spares for "
              <> "half their price.",
          ),
          text("", "YOUR ROBOTS"),
          ..list.index_map(g.run.robots, fn(bot, r) {
            html.div([attribute.class("robot")], [
              text("ally", robot_title(g.scale, bot)),
              html.div([attribute.class("rowbuttons")], [
                case state.repair_price(bot) {
                  0 -> note("dim", "as new")
                  cost if cost > g.run.money ->
                    note(
                      "foe",
                      "Repairs cost "
                        <> int.to_string(cost)
                        <> " scrap; you have "
                        <> int.to_string(g.run.money)
                        <> ". Repair single parts in its tab.",
                    )
                  cost ->
                    act(
                      "Repair all of "
                        <> bot.name
                        <> " · "
                        <> int.to_string(cost)
                        <> " scrap",
                      Repair(r),
                    )
                },
              ]),
            ])
          })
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
  html.div([attribute.class("garage")], [
    html.div([], case parts, robots {
      [], [] -> [text("dim", "  sold out")]
      _, _ -> list.append(parts, robots)
    }),
    view_selected(g),
  ])
}

/// Sell spare parts and chassis for half their price. Pick one to see its
/// cards; its Sell button opens under it.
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
  html.div([attribute.class("garage")], [
    html.div([], case parts, chassis {
      [], [] -> [text("dim", "  nothing spare to sell")]
      _, _ -> list.append(parts, chassis)
    }),
    view_selected(g),
  ])
}

fn scrap(amount: Int) -> String {
  int.to_string(amount) <> " scrap"
}
