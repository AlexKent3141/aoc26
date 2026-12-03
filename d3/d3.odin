package d3

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strings"

main :: proc() {

  data := os.read_entire_file("input.txt", context.allocator) or_else
    panic("Input file not found")
  defer delete(data)

  s := string(data)

  grid := make([dynamic]string)
  defer delete(grid)

  for line in strings.split_lines_iterator(&s) {
    append(&grid, line)
  }

  on_grid :: proc(grid: []string, x, y: int) -> bool {
    return x >= 0 && y >= 0 && x < len(grid[0]) && y < len(grid)
  }

  count_squares :: proc(grid: []string, dx, dy: int) -> int {
    offsets := [3][2]int { { dx, dy }, { -dy, dx }, { -dx, -dy } }
    total := 0
    for y in 0..<len(grid) - (dx + dy) {
      for x in dy..<len(grid) - dx {
        if grid[y][x] != '#' do continue

        is_square := true
        nx, ny := x, y
          
        for o in 0..<3 {
          nx += offsets[o][0]
          ny += offsets[o][1]

          if !on_grid(grid, nx, ny) {
            is_square = false
            break
          }

          if grid[ny][nx] != '#' {
            is_square = false
            break
          }
        }

        if is_square do total += 1
      }
    }

    return total
  }

  p1 := 0

  for dx in 1..<len(grid) {
    p1 += count_squares(grid[:], dx, 0)
  }

  p2 := 0

  for dx in 1..<len(grid) {
    for dy in 0..<len(grid) {
      p2 += count_squares(grid[:], dx, dy)
    }
  }

  fmt.println("P1:", p1, "P2:", p2)
}
