//// Campaigns on autopilot: players who keep their profile from run to run
//// (see docs/META.md), to see how fast progress comes.
////
//// Each player starts as a new profile and plays `runs` runs in a row. A
//// run is the run autopilot (`run.autoplay`), which here also buys the
//// shops' blueprints with money it has left. Between runs, in the hangar:
////
//// - **Research:** while the truck has room for a robot with no chassis
////   for it, the cheapest found chassis (saving Data for it, researching
////   nothing else meanwhile); otherwise the cheapest found blueprints,
////   while the Data lasts. Nothing is sold (selling the surplus was tried:
////   it made no difference).
//// - **Designs:** one per robot the truck carries, from the researched
////   copies left: for every chassis, weapon and battery that build
////   together, add armor and other parts as the run autopilot would
////   (`run.worth`), and keep the priciest robot.
////
//// Run with `gleam run -m campaign`.

import gleam/dict
import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/option
import gleam/order
import gleam/result
import gleam/string
import robots/construction/builder
import robots/construction/part.{type Component}
import robots/meta/blueprint.{type Blueprint, ChassisBlueprint, PartBlueprint}
import robots/meta/profile.{type Profile, Design, Profile}
import robots/run/price
import robots/run/state
import run

/// Players, each a separate campaign.
const players = 64

/// Runs per player.
const runs = 30

/// The run numbers the report shows.
const checkpoints = [1, 2, 3, 5, 10, 15, 20, 25, 30]

@external(erlang, "tournament_ffi", "parallel_map")
fn parallel_map(items: List(a), f: fn(a) -> b) -> List(b) {
  list.map(items, f)
}

/// One run of a campaign: how it went and the profile it started with.
type Entry {
  Entry(
    level: Int,
    data: Int,
    found: Int,
    robots: Int,
    /// Robots at the start that can fight (the rest are unfinished).
    fighting: Int,
    /// 1 when the run started with an unfinished robot and finished it.
    finished: Int,
    researched: Int,
    profile_data: Int,
    /// Who ended the run ("" if it beat the last level).
    killer: String,
  )
}

pub fn main() -> Nil {
  io.println(
    "AUTOPILOT CAMPAIGNS ("
    <> int.to_string(players)
    <> " players × "
    <> int.to_string(runs)
    <> " runs; buys shop blueprints, researches, redesigns)",
  )
  list.each([KeepTinker, Redesign], fn(policy) {
    io.println("\n== " <> string.inspect(policy))
    let campaigns =
      parallel_map(int.range(1, players + 1, [], list.prepend), campaign(
        _,
        policy,
      ))
    report(campaigns)
  })
}

/// What the hangar does with research between runs.
type Policy {
  /// Keep the Tinker design: the baseline, what research alone gives.
  KeepTinker
  /// Redesign a robot for every one the truck carries.
  Redesign
}

fn campaign(player: Int, policy: Policy) -> List(Entry) {
  let #(_, entries) =
    list.map_fold(
      int.range(1, runs + 1, [], list.prepend),
      profile.new(),
      fn(p, r) {
        let p = research(p)
        let p = case policy {
          KeepTinker -> p
          Redesign -> redesign(p)
        }
        let assert Ok(start) = profile.start(p, player * 1000 + r)
        let #(ending, fights) =
          run.autoplay(
            start,
            player * 1000 + r,
            run.Style(buy_blueprints: True),
          )
        let entry =
          Entry(
            level: ending.level,
            data: ending.data,
            found: ending.blueprints,
            robots: list.length(start.robots),
            fighting: list.length(state.fighters(start)),
            // A battle with more robots than could fight at the start: an
            // unfinished one was finished (or one was built or bought).
            finished: case
              list.length(state.fighters(start)) < list.length(start.robots)
            {
              True ->
                list.count(fights, fn(f) {
                  f.fighters > list.length(state.fighters(start))
                })
                |> int.min(1)
              False -> 0
            },
            researched: list.length(p.researched),
            killer: ending.killer,
            profile_data: p.data,
          )
        #(profile.finish(p, ending.final), entry)
      },
    )
  entries
}

// HANGAR ----------------------------------------------------------------------

fn research(p: Profile) -> Profile {
  // Room in the truck with no chassis to build a robot on: the next chassis
  // comes first (a second robot needs one; parts are plentiful).
  let chassis_short =
    list.count(p.researched, is_chassis) < p.truck
    && list.any(p.found, is_chassis)
  let candidates = case chassis_short {
    True -> list.filter(p.found, is_chassis)
    False -> p.found
  }
  let cheapest =
    list.sort(candidates, fn(a, b) {
      int.compare(blueprint.research_cost(a), blueprint.research_cost(b))
    })
  case cheapest {
    [b, ..] ->
      case profile.research(p, b) {
        Ok(p) -> research(p)
        // Save up for it.
        Error(_) -> p
      }
    [] -> p
  }
}

fn is_chassis(b: Blueprint) -> Bool {
  case b {
    ChassisBlueprint(_) -> True
    _ -> False
  }
}

/// A design per robot the truck carries, best first, each from the copies
/// the ones before left.
fn redesign(p: Profile) -> Profile {
  let #(_, designs) =
    list.map_fold(
      list.reverse(int.range(1, p.truck + 1, [], list.prepend)),
      p.researched,
      fn(pool, i) {
        // The first robot must fight; the others may be unfinished.
        let design = case best_design(pool), i > 1 {
          Ok(design), _ -> Ok(design)
          Error(Nil), True -> unfinished_design(pool)
          Error(Nil), False -> Error(Nil)
        }
        case design {
          Ok(#(chassis, parts)) -> {
            let used = [
              ChassisBlueprint(chassis),
              ..list.map(parts, PartBlueprint)
            ]
            #(remove_all(pool, used), [
              Design("Robot " <> int.to_string(i), chassis, parts),
            ])
          }
          Error(Nil) -> #(pool, [])
        }
      },
    )
  case list.flatten(designs) {
    [] -> p
    designs -> Profile(..p, designs:)
  }
}

fn best_design(
  pool: List(Blueprint),
) -> Result(#(String, List(Component)), Nil) {
  let parts =
    list.filter_map(pool, fn(b) {
      case b {
        PartBlueprint(c) -> Ok(c)
        _ -> Error(Nil)
      }
    })
  let chassis =
    list.filter_map(pool, fn(b) {
      case b {
        ChassisBlueprint(name) -> blueprint.chassis(name)
        _ -> Error(Nil)
      }
    })
    |> list.unique
  let of_kind = fn(kind) {
    list.unique(list.filter(parts, fn(c: Component) { c.kind == kind }))
  }
  list.flat_map(chassis, fn(c) {
    list.flat_map(of_kind(part.Weapon), fn(w) {
      list.filter_map(of_kind(part.Battery), fn(b) {
        case builder.build("", c, [w, b]) {
          Ok(_) -> {
            let rest = remove_all(parts, [w, b])
            let bot = fill(state.Bot("", c, [w, b]), rest)
            Ok(#(score(bot), #(c.name, bot.parts)))
          }
          Error(_) -> Error(Nil)
        }
      })
    })
  })
  |> list.sort(fn(a, b) { int.compare(b.0, a.0) })
  |> list.first
  |> fn(best) {
    case best {
      Ok(#(_, design)) -> Ok(design)
      Error(Nil) -> Error(Nil)
    }
  }
}

/// When no complete robot can be built: the priciest chassis with the
/// priciest weapon or battery that fits it, and the armor that fits, to be
/// finished in a run.
fn unfinished_design(
  pool: List(Blueprint),
) -> Result(#(String, List(Component)), Nil) {
  let parts =
    list.filter_map(pool, fn(b) {
      case b {
        PartBlueprint(c) -> Ok(c)
        _ -> Error(Nil)
      }
    })
    |> list.sort(fn(a, b) { int.compare(price.of(b), price.of(a)) })
  let chassis =
    list.filter_map(pool, fn(b) {
      case b {
        ChassisBlueprint(name) -> blueprint.chassis(name)
        _ -> Error(Nil)
      }
    })
    |> list.unique
  let add = fn(bot: state.Bot, p: Component) {
    let with = state.Bot(..bot, parts: list.append(bot.parts, [p]))
    case state.fits(with) {
      Ok(Nil) -> with
      Error(_) -> bot
    }
  }
  list.map(chassis, fn(c) {
    let bare = state.Bot("", c, [])
    let essential =
      list.find(parts, fn(p) {
        { p.kind == part.Weapon || p.kind == part.Battery }
        && state.fits(state.Bot(..bare, parts: [p])) == Ok(Nil)
      })
    let bot = case essential {
      Ok(p) -> state.Bot(..bare, parts: [p])
      Error(Nil) -> bare
    }
    let armor =
      list.filter(remove_all(parts, bot.parts), fn(p: Component) {
        p.kind == part.Armor
      })
    let bot = list.fold(armor, bot, add)
    #(score(bot), #(c.name, bot.parts))
  })
  |> list.sort(fn(a, b) { int.compare(b.0, a.0) })
  |> list.first
  |> result.map(fn(best) { best.1 })
}

/// Add the spares worth it, armor first, then the priciest.
fn fill(bot: state.Bot, spares: List(Component)) -> state.Bot {
  let ordered =
    list.sort(spares, fn(a, b) {
      case a.kind == part.Armor, b.kind == part.Armor {
        True, False -> order.Lt
        False, True -> order.Gt
        _, _ -> int.compare(price.of(b), price.of(a))
      }
    })
  list.fold(ordered, bot, fn(bot, p) {
    case run.worth(bot, p) {
      True -> state.Bot(..bot, parts: list.append(bot.parts, [p]))
      False -> bot
    }
  })
}

fn score(bot: state.Bot) -> Int {
  price.of_chassis(bot.chassis) + int.sum(list.map(bot.parts, price.of))
}

fn remove_all(items: List(a), remove: List(a)) -> List(a) {
  list.fold(remove, items, fn(items, x) { remove_one(items, x) })
}

fn remove_one(items: List(a), item: a) -> List(a) {
  case items {
    [] -> []
    [x, ..rest] if x == item -> rest
    [x, ..rest] -> [x, ..remove_one(rest, item)]
  }
}

// REPORT ----------------------------------------------------------------------

fn report(campaigns: List(List(Entry))) -> Nil {
  io.println(
    "  run   reach L2  reach L3  reach L4  reach L5  beat L5  robots  fighting  unfinished  finished  researched  data/run  found/run  data banked",
  )
  list.each(checkpoints, fn(n) {
    let at =
      list.filter_map(campaigns, fn(c) { list.drop(c, n - 1) |> list.first })
    let share = fn(f) {
      int.to_string(list.count(at, f) * 100 / list.length(at)) <> "%"
    }
    let avg = fn(f) {
      float.to_string(float.to_precision(
        int.to_float(int.sum(list.map(at, f))) /. int.to_float(list.length(at)),
        1,
      ))
    }
    io.println(
      "  "
      <> string.pad_start(int.to_string(n), 3, " ")
      <> string.pad_start(share(fn(e: Entry) { e.level >= 2 }), 11, " ")
      <> string.pad_start(share(fn(e: Entry) { e.level >= 3 }), 10, " ")
      <> string.pad_start(share(fn(e: Entry) { e.level >= 4 }), 10, " ")
      <> string.pad_start(share(fn(e: Entry) { e.level >= 5 }), 10, " ")
      <> string.pad_start(
        share(fn(e: Entry) { e.level > run.last_level }),
        9,
        " ",
      )
      <> string.pad_start(avg(fn(e: Entry) { e.robots }), 8, " ")
      <> string.pad_start(avg(fn(e: Entry) { e.fighting }), 10, " ")
      <> string.pad_start(
        share(fn(e: Entry) { e.robots > e.fighting }),
        12,
        " ",
      )
      <> string.pad_start(share(fn(e: Entry) { e.finished > 0 }), 10, " ")
      <> string.pad_start(avg(fn(e: Entry) { e.researched }), 12, " ")
      <> string.pad_start(avg(fn(e: Entry) { e.data }), 10, " ")
      <> string.pad_start(avg(fn(e: Entry) { e.found }), 11, " ")
      <> string.pad_start(avg(fn(e: Entry) { e.profile_data }), 13, " "),
    )
  })
  // What ends the runs on each level, over the whole campaign.
  let all = list.flatten(campaigns)
  list.each([1, 2, 3], fn(level) {
    let ended = list.filter(all, fn(e: Entry) { e.level == level })
    let counts =
      list.fold(ended, dict.new(), fn(d, e: Entry) {
        dict.upsert(d, e.killer, fn(n) { option.unwrap(n, 0) + 1 })
      })
      |> dict.to_list
      |> list.sort(fn(a, b) { int.compare(b.1, a.1) })
      |> list.take(5)
    io.println(
      "\n  ended on level "
      <> int.to_string(level)
      <> " ("
      <> int.to_string(list.length(ended))
      <> " runs): "
      <> string.join(
        list.map(counts, fn(c) {
          c.0
          <> " "
          <> int.to_string(c.1 * 100 / int.max(1, list.length(ended)))
          <> "%"
        }),
        ", ",
      ),
    )
  })
  // Across each third of the campaign, so luck evens out.
  let thirds = [#(1, 10), #(11, 20), #(21, 30)]
  io.println("\n  runs    reach L2  reach L3  reach L4  reach L5  beat L5")
  list.each(thirds, fn(t) {
    let #(from, to) = t
    let entries =
      list.flat_map(campaigns, fn(c) {
        c |> list.drop(from - 1) |> list.take(to - from + 1)
      })
    let share = fn(f) {
      int.to_string(list.count(entries, f) * 100 / list.length(entries)) <> "%"
    }
    io.println(
      "  "
      <> string.pad_end(int.to_string(from) <> "-" <> int.to_string(to), 7, " ")
      <> string.pad_start(share(fn(e: Entry) { e.level >= 2 }), 9, " ")
      <> string.pad_start(share(fn(e: Entry) { e.level >= 3 }), 10, " ")
      <> string.pad_start(share(fn(e: Entry) { e.level >= 4 }), 10, " ")
      <> string.pad_start(share(fn(e: Entry) { e.level >= 5 }), 10, " ")
      <> string.pad_start(
        share(fn(e: Entry) { e.level > run.last_level }),
        9,
        " ",
      ),
    )
  })
}
