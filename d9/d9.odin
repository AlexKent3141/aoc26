package d9

import "core:fmt"
import "core:strings"

import "../types"

run :: proc(data: []u8) -> (types.AOC_Return_Type, types.AOC_Return_Type) {

  Tile :: struct {
    symbol: u8,
    up, down, left, right: Maybe(bool)
  }

  tiles := [128]Tile {}
  tiles['#'] = { '#', false, false, false, false }
  tiles['.'] = { '.', nil, nil, nil, nil }
  tiles['|'] = { '|', true, true, false, false }
  tiles['-'] = { '-', false, false, true, true }
  tiles['F'] = { 'F', false, true, false, true }
  tiles['7'] = { '7', false, true, true, false }
  tiles['L'] = { 'L', true, false, false, true }
  tiles['J'] = { 'J', true, false, true, false }

  neighbours_from_char :: proc(sym: u8, row, col: int, tile_set: []Tile) -> [2][2]int {
    assert(sym != '.' && sym != '.')
    t := tile_set[sym]

    res := [2][2]int{}

    idx := 0
    if t.up.? {
      res[idx][0] = row - 1
      res[idx][1] = col
      idx += 1
    }
    if t.down.? {
      res[idx][0] = row + 1
      res[idx][1] = col
      idx += 1
    }
    if t.left.? {
      res[idx][0] = row
      res[idx][1] = col - 1
      idx += 1
    }
    if t.right.? {
      res[idx][0] = row
      res[idx][1] = col + 1
      idx += 1
    }

    return res
  }

  possible_tiles :: proc(row, col: int, grid_size: int, grid: [][]u8, tile_set: []Tile, output: ^[dynamic]Tile) {
    blocker := tile_set['#']
    assert(blocker.symbol == '#')

    symbols := []u8 { '|', '-', 'F', '7', 'L', 'J' }

    for c in symbols {
      t := tile_set[c]

      // Does this tile fit here?
      fits := true
      if fits {
        n := row > 0 ? tile_set[grid[row - 1][col]] : blocker
        fits &= (n.down == nil || t.up.? == n.down.?)
      }
      if fits {
        n := row < grid_size - 1 ? tile_set[grid[row + 1][col]] : blocker
        fits &= (n.up == nil || t.down.? == n.up.?)
      }
      if fits {
        n := col > 0 ? tile_set[grid[row][col - 1]] : blocker
        fits &= (n.right == nil || t.left.? == n.right.?)
      }
      if fits {
        n := col < grid_size - 1 ? tile_set[grid[row][col + 1]] : blocker
        fits &= (n.left == nil || t.right.? == n.left.?)
      }

      if fits {
        append(output, t)
      }
    }
  }

  score_grid :: proc(grid: [][]u8, tile_costs: $T) -> int {
    total := 0
    for row, row_index in grid {
      for val, col_index in row {
        if val != '.' && val != '#' {
          base_cost := tile_costs[val]
          position_cost := 1 + row_index + col_index * 1000
          total += base_cost * position_cost
        }
      }
    }

    return total
  }

  print_grid :: proc(grid: [][]u8) {
    for row in grid {
      fmt.println(string(row))
    }
    fmt.println()
  }

  fill_in_forced :: proc(grid: [][]u8, tiles: []Tile, modified: Maybe(^[]bool)) {
    poss := make([dynamic]Tile)
    defer delete(poss)

    grid_size := len(grid)
    progress := true
    for progress {
      progress = false
      for row in 0..<grid_size {
        for col in 0..<grid_size {
          if grid[row][col] != '.' do continue

          possible_tiles(row, col, grid_size, grid[:], tiles, &poss)
          defer clear(&poss)

          if len(poss) == 1 {
            grid[row][col] = poss[0].symbol
            progress = true

            if modified != nil do modified.?[row * grid_size + col] = true
          }
        }
      }
    }
  }

  tile_costs := [128]int {}
  tile_costs['|'] = 2
  tile_costs['-'] = 3
  tile_costs['F'] = 5
  tile_costs['7'] = 7
  tile_costs['L'] = 11
  tile_costs['J'] = 13

  s := string(data)

  // Read in the grid.
  grid := make([dynamic][]u8)
  defer delete(grid)

  for line in strings.split_lines_iterator(&s) {
    append(&grid, transmute([]u8)line)
  }

  fill_in_forced(grid[:], tiles[:], nil)

  p1 := score_grid(grid[:], tile_costs)

  // Fill in the rest of the cells.
  // Let's try a depth-first search first.
  // We'll need to incrementally make decisions, fill in the options that follow,
  // and when a contradiction occurs fall back on the previous state.
  solve_p2 :: proc(current_grid: [][]u8, tile_set: []Tile, solution: ^[][]u8) -> bool {
    // Pick next option.
    // TODO: We could be a bit smarter here and pick the next option with fewest options.
    grid_size := len(current_grid)

    num_available_locs := 0
    for row in 0..<grid_size {
      for col in 0..<grid_size {
        if current_grid[row][col] != '#' do num_available_locs += 1
      }
    }

    target_row, target_col, found := 0, 0, false

    grid_loop: for row in 0..<grid_size {
      for col in 0..<grid_size {
        if current_grid[row][col] == '.' {
          target_row = row
          target_col = col
          found = true
          break grid_loop
        }
      }
    }

    if !found {
      for row in 0..<grid_size {
        for col in 0..<grid_size {
          solution[row][col] = current_grid[row][col]
        }
      }
      return true
    }

    // Iterate the options for the current location.
    // For each one, create a new grid and fill in as many follow-ups as possible
    // before decending to the next depth.
    poss := make([dynamic]Tile)
    defer delete(poss)

    possible_tiles(target_row, target_col, grid_size, current_grid, tile_set, &poss)

    solved := false
    for t in poss {
      // New grid with this tile applied.
      // Do a deep copy.
      next_grid := make([][]u8, grid_size)
      for row, i in current_grid {
        next_grid[i] = make([]u8, len(row))
        copy(next_grid[i], row)
      }

      defer {
        for &row in next_grid {
          delete(row)
        }
        delete(next_grid)
      }

      next_grid[target_row][target_col] = t.symbol

      // Keep track of which locations need to be considered for cycle detection.
      cycle_todo := make([]bool, grid_size * grid_size)
      defer delete(cycle_todo)

      cycle_todo[target_row * grid_size + target_col] = true

      fill_in_forced(next_grid, tile_set, &cycle_todo)

      // Check for cycles.
      bad_cycle := false
      cycle_check: for row in 0..<grid_size {
        for col in 0..<grid_size {
          c := next_grid[row][col]
          if c == '.' || c == '#' do continue

          idx := row * grid_size + col
          if !cycle_todo[idx] do continue

          // Check for cycle.
          cycle_len := 1

          start := [2]int { row, col }
          prev: Maybe([2]int) = nil
          cur := start
          ends := neighbours_from_char(c, cur[0], cur[1], tile_set)
          next := ends[0]
          for next_grid[next[0]][next[1]] != '.' && next != start {
            prev = cur
            cur = next

            cycle_len += 1

            ends = neighbours_from_char(next_grid[cur[0]][cur[1]], cur[0], cur[1], tile_set)
            next = ends[0] == prev.? ? ends[1] : ends[0]

            cycle_todo[next[0] * grid_size + next[1]] = false
          }

          if next == start && cycle_len != num_available_locs {
            // Are any locations empty?
            bad_cycle = true
            break cycle_check
          }
        }
      }

      if bad_cycle {
        continue
      }

      // Next depth.
      if solve_p2(next_grid, tile_set, solution) {
        solved = true
        break
      }
    }

    return solved
  }

  solution := grid[:]
  solve_p2(grid[:], tiles[:], &solution)

//print_grid(solution)

  p2 := score_grid(solution, tile_costs)

  return p1, p2
}
