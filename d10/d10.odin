package d10

import "core:fmt"
import "core:math"
import "core:os"
import "core:strings"
import "core:strconv"
import "core:slice"
import "core:unicode"
import "core:container/queue"
import pq "core:container/priority_queue"
import "core:container/avl"

run :: proc(data: []u8) -> (int, int) {

  Location :: struct {
    x, y: int
  }

  bfs_p1 :: proc(x, y: int, grid: [][]u8) -> Maybe(int) {
    fmt.println("BFS starting at:", y, x)

    Node :: struct {
      x, y: int,
      depth: int
    }

    todo: queue.Queue(Node)
    queue.init(&todo)
    defer queue.destroy(&todo)

    queue.push_back(&todo, Node { x, y, 0 })

    // Maintain a separate cache indicating which locations have already been visited.
    done := make([][]bool, len(grid))
    for i in 0..<len(grid) {
      done[i] = make([]bool, len(grid[i]))
    }

    defer {
      for i in 0..<len(grid) {
        delete(done[i])
      }
      delete(done)
    }

    for queue.len(todo) > 0 {
      current := queue.pop_front(&todo)
      if grid[current.y][current.x] == 'S' {
        // Reached our destination
        fmt.println("Path len:", current.depth)
        return current.depth
      }

      // Consider neighbours.
      OFFSETS :: [4][2]int { {0, 1}, {1, 0}, {0, -1}, {-1, 0} }
      for step in OFFSETS {
        nx := current.x + step[0]
        ny := current.y + step[1]

        if nx < 0 || nx >= len(grid[0]) || ny < 0 || ny >= len(grid) do continue
        if grid[ny][nx] == '#' do continue
        if done[ny][nx] do continue

        done[ny][nx] = true

        queue.push_back(&todo, Node { nx, ny, current.depth + 1 })
      }
    }

    return nil
  }

  bfs_p2 :: proc(locs: []Location, grid: [][]u8) -> Maybe(int) {
    fmt.println("Multi-BFS starting at:", locs)

    MAX_ROBOTS :: 12
    assert(len(locs) <= MAX_ROBOTS)

    Node :: struct {
      locs: [MAX_ROBOTS]Location,
      depth: int,
      grid_height: int
    }

    todo: pq.Priority_Queue(Node)
    pq.init(
      pq = &todo,
      less = proc(n1, n2: Node) -> bool {

        // Heuristic is based on how far we are from the bottom of the grid.
        // All of the targets are at the bottom.
        // We cannot overestimate, otherwise the heuristic becomes inadmissable.
        // Use the largest distance for actual heuristic.
        n1_min_y, n2_min_y:= n1.grid_height, n2.grid_height
        for i in 0..<len(n1.locs) {
          n1_min_y = math.min(n1_min_y , n1.locs[i].y)
          n2_min_y = math.min(n2_min_y , n2.locs[i].y)
        }

        n1_cost := n1.depth
        n2_cost := n2.depth

        n1_heuristic := n1.grid_height - n1_min_y
        n2_heuristic := n1.grid_height - n2_min_y

        n1_estimate := n1_cost + n1_heuristic
        n2_estimate := n2_cost + n2_heuristic

        return n1_estimate < n2_estimate
      },
      swap = pq.default_swap_proc(Node)
    )

    defer pq.destroy(&todo)

    start := Node{}
    copy(start.locs[:], locs[:])
    start.grid_height = len(grid)

    pq.push(&todo, start)

    done: avl.Tree(Node)
    avl.init_cmp(&done, proc(n1, n2: Node) -> slice.Ordering {
      for i in 0..<len(n1.locs) {
        if n1.locs[i].x != n2.locs[i].x {
          return slice.cmp(n1.locs[i].x, n2.locs[i].x)
        }
        if n1.locs[i].y != n2.locs[i].y {
          return slice.cmp(n1.locs[i].y, n2.locs[i].y)
        }
      }

      return slice.Ordering.Equal
    })

    defer avl.destroy(&done)

    for pq.len(todo) > 0 {
      current := pq.pop(&todo)

      // Check if all robots are currently in shelters.
      all_on_shelters := true
      for i in 0..<len(locs) {
        loc := current.locs[i]
        all_on_shelters &= grid[loc.y][loc.x] == 'S'
      }

      if all_on_shelters {
        // Reached our destination
        fmt.println("Path len:", current.depth)
        return current.depth
      }

      // Consider neighbours.
      // The same offset applies to all robots (if possible)
      OFFSETS :: [4][2]int { {0, 1}, {1, 0}, {0, -1}, {-1, 0} }
      for step in OFFSETS {
        next := current

        for idx in 0..<len(locs) {
          loc := &next.locs[idx]

          loc^.x += step[0]
          loc^.y += step[1]

          // If we hit a wall then back up.
          if grid[loc^.y][loc^.x] == '#' {
            loc^.x -= step[0]
            loc^.y -= step[1]
          }
        }

        next.depth += 1

        // Does this state exist, at any depth, in the `done` cache?
        _, inserted, _ := avl.find_or_insert(&done, next)
        if !inserted do continue

        pq.push(&todo, next)
      }
    }

    return nil
  }

  // For part 1 it looks like we can solve each robot independently.
  // Try plain Djikstra for the shortest paths.
  solve :: proc(grid: [][]u8) -> (int, int) {

    locs := make([dynamic]Location)
    defer delete(locs)

    len1 := 0
    for row_idx in 0..<len(grid) {
      for col_idx in 0..<len(grid[row_idx]) {
        if grid[row_idx][col_idx] == '@' {
          len1 += bfs_p1(col_idx, row_idx, grid).?

          append(&locs, Location { col_idx, row_idx })
        }
      }
    }

    len2 := bfs_p2(locs[:], grid).?

    return len1, len2
  }

  s := string(data)

  grid := make([dynamic][]u8)
  defer delete(grid)

  p1 := 1
  p2 := 1

  for line in strings.split_lines_iterator(&s) {
    if len(line) == 0 {
      len1, len2 := solve(grid[:])
      p1 *= len1
      p2 *= len2

      clear(&grid)
    }
    else {
      append(&grid, transmute([]u8)line)
    }
  }

  len1, len2 := solve(grid[:])
  p1 *= len1
  p2 *= len2

  return p1, p2
}
