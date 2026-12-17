import gleam/int
import gleam/list
import robots/rules/rng
import robots/run/map.{type Map, Battle, Boss, Normal, RepairShop}

fn maps() -> List(Map) {
  list.flat_map([1, 2, 3, 4], fn(level) {
    list.map(int.range(1, 26, [], list.prepend), fn(seed) {
      map.generate(level, rng.new(seed)).0
    })
  })
}

fn links(m: Map) -> List(#(map.Node, map.Node)) {
  list.flat_map(m.nodes, fn(n) { list.map(map.next(m, n), fn(to) { #(n, to) }) })
}

pub fn rows_have_the_right_widths_test() {
  list.each(maps(), fn(m) {
    list.each(int.range(0, map.rows, [], list.prepend), fn(r) {
      let width = list.length(map.row(m, r))
      assert width >= map.min_width && width <= map.max_width
    })
    assert list.length(map.row(m, map.rows)) == 1
    // Ids number the nodes row by row, left to right.
    assert list.map(m.nodes, fn(n) { n.id })
      == int.range(0, list.length(m.nodes), [], list.prepend) |> list.reverse
  })
}

pub fn every_node_has_a_way_in_and_on_test() {
  list.each(maps(), fn(m) {
    let targets = list.map(links(m), fn(link) { { link.1 }.id })
    list.each(m.nodes, fn(n) {
      case n.row {
        0 -> Nil
        _ -> {
          assert list.contains(targets, n.id)
        }
      }
      case n.row == map.rows {
        True -> {
          assert n.next == []
        }
        False -> {
          assert n.next != []
        }
      }
    })
  })
}

pub fn links_go_to_the_next_row_without_crossing_test() {
  list.each(maps(), fn(m) {
    let pairs = links(m)
    list.each(pairs, fn(link) {
      assert { link.1 }.row == { link.0 }.row + 1
    })
    // Two links between the same rows cross when their ends are in
    // opposite orders (ids grow left to right within a row).
    list.each(pairs, fn(a) {
      list.each(pairs, fn(b) {
        assert !{ { a.0 }.id < { b.0 }.id && { a.1 }.id > { b.1 }.id }
      })
    })
  })
}

pub fn events_follow_the_row_rules_test() {
  list.each(maps(), fn(m) {
    list.each(m.nodes, fn(n) {
      case n.row, n.event {
        0, Battle(tier: Normal, ..) -> Nil
        0, _ -> panic as "row 0 must be ordinary enemies"
        1, Battle(tier: map.Strong, ..) -> panic as "no strong enemy in row 1"
        r, Battle(tier: Boss, ..) if r == map.rows -> Nil
        r, _ if r == map.rows -> panic as "the boss row is a boss"
        _, Battle(tier: Boss, ..) -> panic as "a boss before the last row"
        _, _ -> Nil
      }
    })
  })
}

pub fn repair_shops_are_on_some_branches_of_the_shop_rows_test() {
  list.each(maps(), fn(m) {
    let shop_rows = map.shop_rows(m.level)
    list.each(int.range(0, map.rows + 1, [], list.prepend), fn(r) {
      let row = map.row(m, r)
      let shops = list.count(row, fn(n) { n.event == RepairShop })
      case list.contains(shop_rows, r) {
        // At least one shop, never the whole row.
        True -> {
          assert shops >= 1 && shops < list.length(row)
        }
        False -> {
          assert shops == 0
        }
      }
    })
    // Never a shop right after a shop.
    list.each(links(m), fn(link) {
      assert !{
        { link.0 }.event == RepairShop && { link.1 }.event == RepairShop
      }
    })
  })
}

pub fn one_workshop_on_each_workshop_row_test() {
  list.each(maps(), fn(m) {
    list.each(int.range(0, map.rows + 1, [], list.prepend), fn(r) {
      let workshops =
        list.count(map.row(m, r), fn(n) { n.event == map.Workshop })
      case list.contains(map.workshop_rows(m.level), r) {
        True -> {
          assert workshops == 1
        }
        False -> {
          assert workshops == 0
        }
      }
    })
  })
}

pub fn all_three_event_kinds_appear_in_the_middle_test() {
  let middle =
    list.flat_map(maps(), fn(m) {
      list.filter(m.nodes, fn(n) { n.row >= 2 && n.row < map.rows })
    })
  let kind = fn(n: map.Node) {
    case n.event {
      Battle(tier:, ..) -> map.tier_name(tier)
      RepairShop -> "shop"
      map.Workshop -> "workshop"
      map.CrashSite(..) -> "crash site"
      map.OverclockBay -> "overclock bay"
      map.FusionPress -> "fusion press"
      map.Archive -> "archive"
    }
  }
  let kinds = list.unique(list.map(middle, kind))
  assert list.contains(kinds, "enemy")
  assert list.contains(kinds, "strong enemy")
  assert list.contains(kinds, "shop")
}

pub fn maps_are_reproducible_test() {
  assert map.generate(2, rng.new(7)).0 == map.generate(2, rng.new(7)).0
  assert map.generate(2, rng.new(7)).0 != map.generate(2, rng.new(8)).0
}

pub fn reachable_follows_links_to_the_boss_test() {
  list.each(maps(), fn(m) {
    let assert Ok(boss) = list.last(m.nodes)
    // From the start, everything is reachable.
    assert list.length(map.reachable(m, map.start(m))) == list.length(m.nodes)
    // From any node: itself, only later rows, and always the boss.
    list.each(m.nodes, fn(n) {
      let ids = map.reachable(m, [n])
      assert list.contains(ids, n.id)
      assert list.contains(ids, boss.id)
      list.each(ids, fn(id) {
        let assert Ok(other) = map.node(m, id)
        assert other.row >= n.row
      })
    })
  })
}

pub fn mysteries_are_only_in_the_middle_and_never_shops_test() {
  let nodes = list.flat_map(maps(), fn(m) { m.nodes })
  let hidden = list.filter(nodes, fn(n) { n.hidden })
  assert hidden != []
  assert list.all(hidden, fn(n) {
    n.row > 0
    && n.row < map.rows
    && n.event != RepairShop
    && n.event != map.Workshop
  })
}

pub fn crash_sites_hide_behind_mysteries_test() {
  let nodes = list.flat_map(maps(), fn(m) { m.nodes })
  let crashes =
    list.filter(nodes, fn(n) {
      case n.event {
        map.CrashSite(..) -> True
        _ -> False
      }
    })
  assert crashes != []
  assert list.all(crashes, fn(n) { n.hidden })
  // Every wreck holds at least one part and some scrap.
  assert list.all(crashes, fn(n) {
    case n.event {
      map.CrashSite(parts:, money:, ..) -> parts != [] && money > 0
      _ -> False
    }
  })
}

pub fn some_mysteries_are_ambushes_test() {
  let nodes = list.flat_map(maps(), fn(m) { m.nodes })
  assert list.any(nodes, fn(n) {
    case n.hidden, n.event {
      True, Battle(..) -> True
      _, _ -> False
    }
  })
}

fn battles_on(level: Int) -> List(map.Event) {
  int.range(1, 41, [], list.prepend)
  |> list.flat_map(fn(seed) { map.generate(level, rng.new(seed)).0.nodes })
  |> list.map(fn(n) { n.event })
  |> list.filter(fn(e) {
    case e {
      Battle(..) -> True
      _ -> False
    }
  })
}

pub fn no_reinforcements_on_level_1_test() {
  assert list.all(battles_on(1), fn(e) {
    case e {
      Battle(reinforcements: [], ..) -> True
      _ -> False
    }
  })
}

pub fn level_2_strong_battles_sometimes_bring_reinforcements_test() {
  let level_2 = battles_on(2)
  // Some strong battles have a reinforcement, some don't; no other tier has.
  assert list.any(level_2, fn(e) {
    case e {
      Battle(tier: map.Strong, reinforcements: [_], ..) -> True
      _ -> False
    }
  })
  assert list.any(level_2, fn(e) {
    case e {
      Battle(tier: map.Strong, reinforcements: [], ..) -> True
      _ -> False
    }
  })
  assert list.all(level_2, fn(e) {
    case e {
      Battle(tier: map.Strong, ..) | Battle(reinforcements: [], ..) -> True
      _ -> False
    }
  })
}

pub fn bosses_never_bring_reinforcements_test() {
  assert list.all(list.flat_map([1, 2, 3, 4], battles_on), fn(e) {
    case e {
      Battle(tier: Boss, reinforcements: [_, ..], ..) -> False
      _ -> True
    }
  })
}
