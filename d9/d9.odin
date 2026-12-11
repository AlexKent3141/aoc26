#+feature dynamic-literals

package d9

import "core:fmt"
import "core:math"
import "core:os"
import "core:strings"
import "core:strconv"
import "core:slice"
import "core:unicode"

run :: proc(data: []u8) -> (int, int) {

  Connection_Set :: struct {
    up, down, left, right: Maybe(bool)
  }

  is_connected_from_below := proc(c: u8) -> Maybe(bool) {
    if c == '.' do return nil
    if c == '#' do return false
    return c == '|' || c == 'F' || c == '7'
  }

  is_connected_from_above := proc(c: u8) -> Maybe(bool) {
    if c == '.' do return nil
    if c == '#' do return false
    return c == '|' || c == 'L' || c == 'J'
  }

  is_connected_from_left := proc(c: u8) -> Maybe(bool) {
    if c == '.' do return nil
    if c == '#' do return false
    return c == '-' || c == '7' || c == 'J'
  }

  is_connected_from_right := proc(c: u8) -> Maybe(bool) {
    if c == '.' do return nil
    if c == '#' do return false
    return c == '-' || c == 'L' || c == 'F'
  }

  connections_to_rune :: proc(c: Connection_Set) -> Maybe(u8) {
    // If two connections are solidly established we can deduce
    if c.up != nil && c.up.? {
      if c.down != nil && c.down.? do return '|'
      if c.left != nil && c.left.? do return 'J'
      if c.right != nil && c.right.? do return 'L'
    } if c.down != nil && c.down.? {
      if c.left != nil && c.left.? do return '7'
      if c.right != nil && c.right.? do return 'F'
    }
    if c.left != nil && c.left.? && c.right != nil && c.right.? do return '-'

    // If only two connections are possible we can also decide.
    if c.up != nil && !c.up.? {
      if c.down != nil && !c.down.? do return '-'
      if c.left != nil && !c.left.? do return 'F'
      if c.right != nil && !c.right.? do return '7'
    }
    if c.down != nil && !c.down.? {
      if c.left != nil && !c.left.? do return 'L'
      if c.right != nil && !c.right.? do return 'J'
    }
    if c.left != nil && !c.left.? && c.right != nil && !c.right.? do return '|'

    return nil
  }

  s := string(data)

  grid := make([dynamic][]u8)
  defer delete(grid)

  for line in strings.split_lines_iterator(&s) {
    append(&grid, transmute([]u8)line)
  }

  fmt.println(grid)

  grid_size := len(grid)

  tile_costs := map[u8]int {
    '|' = 2,
    '-' = 3,
    'F' = 5,
    '7' = 7,
    'L' = 11,
    'J' = 13,
  }

  progress := true
  for progress {
    progress = false
    for row in 0..<grid_size {
      for col in 0..<grid_size {
        if grid[row][col] != '.' do continue

        // Deduce the shape if there is only one option.
        set := Connection_Set{}

        set.up = row > 0 ? is_connected_from_below(grid[row - 1][col]) : false
        set.down = row < grid_size - 1 ? is_connected_from_above(grid[row + 1][col]) : false
        set.left = col > 0 ? is_connected_from_right(grid[row][col - 1]) : false
        set.right = col < grid_size - 1 ? is_connected_from_left(grid[row][col + 1]) : false

        // Can we deduce the shape?
        r := connections_to_rune(set)
        if r != nil {
          fmt.println("Can place", r.?, "at", row, col)
          grid[row][col] = r.?
          progress = true
        }
      }
    }
  }

  p1 := 0

  for row, row_index in grid {
    fmt.println(string(row[:]))
    for val, col_index in row {
      val := cast(int)val
      col_index := cast(int)col_index
      if val != '.' && val != '#' {
        base_cost := tile_costs[cast(u8)val]
        position_cost := 1 + row_index + col_index * 1000
        p1 += base_cost * position_cost
      }
    }
  }

  return p1, 0
}
