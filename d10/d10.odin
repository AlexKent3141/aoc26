package d10

import "core:fmt"
import "core:math"
import "core:strings"
import "core:slice"
import "core:container/queue"
import pq "core:container/priority_queue"

import "../types"

run :: proc(data: []u8) -> (types.AOC_Return_Type, types.AOC_Return_Type) {

  Location :: struct {
    x, y: int
  }

  // I want to construct a distance map from each location on the grid to the target.
  calculate_distances :: proc(x, y: int, grid: [][]u8, distance_map: ^[][]int) -> (int, int) {
    fmt.println("BFS ending at:", y, x)

    assert(grid[y][x] == 'S')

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

    x_start, y_start: Maybe(int)

    for queue.len(todo) > 0 {
      current := queue.pop_front(&todo)

      if grid[current.y][current.x] == '@' {
        // Cache the starting location.
        x_start = current.x
        y_start = current.y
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

        distance_map[ny][nx] = current.depth + 1

        queue.push_back(&todo, Node { nx, ny, current.depth + 1 })
      }
    }

    assert(x_start != nil)
    assert(y_start != nil)

    return x_start.?, y_start.?
  }

  a_star :: proc(locs: []Location, grid: [][]u8, distance_map: ^[][]int) -> Maybe(int) {
    fmt.println("Multi-BFS starting at:", locs)
    MAX_ROBOTS :: 12
    assert(len(locs) <= MAX_ROBOTS)

    Node :: struct {
      locs: [MAX_ROBOTS]Location,
      num_locs: int,
      depth: int,
      heuristic: int,

      // Needed for the A* heuristic.
      distance_map: ^[][]int
    }

    todo: pq.Priority_Queue(Node)
    pq.init(
      pq = &todo,
      less = proc(n1, n2: Node) -> bool {

        n1_estimate := n1.depth + n1.heuristic
        n2_estimate := n2.depth + n2.heuristic

        return n1_estimate < n2_estimate
      },
      swap = pq.default_swap_proc(Node)
    )

    defer pq.destroy(&todo)

    start := Node{}
    copy(start.locs[:], locs[:])
    start.num_locs = len(locs)
    start.distance_map = distance_map

    pq.push(&todo, start)

    loc_hash :: proc(locs: []Location) -> int {
      h := 0
      P :: 53
      mul := 1

      for loc in locs {
        h += loc.x * mul
        mul *= P
        h += loc.y * mul
        mul *= P
      }

      return h
    }

    done := make(map[int]int)
    defer delete(done)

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
        heuristic :: proc(n: Node) -> int {
          // The maximum distance of any single location to its target.
          n_max := 0
          for i in 0..<n.num_locs {
            n_max = math.max(n_max, n.distance_map[n.locs[i].y][n.locs[i].x])
          }

          return n_max
        }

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
        h := loc_hash(next.locs[:next.num_locs])
        existing_depth, found := done[h]
        if found {
          if next.depth >= existing_depth do continue
        }

        done[h] = next.depth

        next.heuristic = heuristic(next)

        pq.push(&todo, next)
      }
    }

    return nil
  }

  solve_subgrid :: proc(grid: [][]u8) -> (int, int) {

    locs := make([dynamic]Location)
    defer delete(locs)

    distance_map := make([][]int, len(grid))
    for i in 0..<len(grid) {
      distance_map[i] = make([]int, len(grid[i]))
    }

    defer {
      for &row in distance_map {
        delete(row)
      }
      delete(distance_map)
    }

    len1 := 0
    for row_idx in 0..<len(grid) {
      for col_idx in 0..<len(grid[row_idx]) {
        if grid[row_idx][col_idx] == 'S' {
          // BFS/flood-fill to find the shortest path to the destination *while*
          // caching the full distance map.
          // We need the distances to the destination to speed up the A* used in P2.
          col_start, row_start := calculate_distances(col_idx, row_idx, grid, &distance_map)
          len1 += distance_map[row_start][col_start]

          append(&locs, Location { col_start, row_start })
        }
      }
    }

    len2 := a_star(locs[:], grid, &distance_map).?

    return len1, len2
  }

  s := string(data)

  grid := make([dynamic][]u8)
  defer delete(grid)

  p1 := 1
  p2 := 1

  for line in strings.split_lines_iterator(&s) {
    if len(line) == 0 {
      len1, len2 := solve_subgrid(grid[:])
      p1 *= len1
      p2 *= len2

      clear(&grid)
    }
    else {
      append(&grid, transmute([]u8)line)
    }
  }

  len1, len2 := solve_subgrid(grid[:])
  p1 *= len1
  p2 *= len2

  return p1, p2
}
