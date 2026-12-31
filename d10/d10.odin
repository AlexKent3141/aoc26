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
    x, y: i8
  }

  // Find the path length and the destination.
  bfs_p1 :: proc(x, y: int, grid: [][]u8) -> (Maybe(int), Location) {
    fmt.println("BFS starting at:", y, x)

    Node :: struct {
      x, y: i8,
      depth: int
    }

    todo: queue.Queue(Node)
    queue.init(&todo)
    defer queue.destroy(&todo)

    queue.push_back(&todo, Node { cast(i8)x, cast(i8)y, 0 })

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
        return current.depth, Location{current.x, current.y}
      }

      // Consider neighbours.
      OFFSETS :: [4][2]i8 { {0, 1}, {1, 0}, {0, -1}, {-1, 0} }
      for step in OFFSETS {
        nx := current.x + step[0]
        ny := current.y + step[1]

        if nx < 0 || nx >= cast(i8)len(grid[0]) || ny < 0 || ny >= cast(i8)len(grid) do continue
        if grid[ny][nx] == '#' do continue
        if done[ny][nx] do continue

        done[ny][nx] = true

        queue.push_back(&todo, Node { nx, ny, current.depth + 1 })
      }
    }

    return nil, {}
  }

  bfs_p2 :: proc(locs: []Location, grid: [][]u8, targets: ^[dynamic]Location) -> Maybe(int) {
    fmt.println("Multi-BFS starting at:", locs)
    fmt.println("Targets:", targets^)
    MAX_ROBOTS :: 12
    assert(len(locs) <= MAX_ROBOTS)

    Node :: struct {
      locs: [MAX_ROBOTS]Location,
      num_locs: int,
      depth: int,
      heuristic: int,

      // Needed for the A* heuristic.
      targets: ^[dynamic]Location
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
    start.targets = targets

    pq.push(&todo, start)

    loc_hash :: proc(locs: []Location) -> int {
      h := 0
      P :: 53
      mul := 1

      for loc in locs {
        h += cast(int)loc.x * mul
        mul *= P
        h += cast(int)loc.y * mul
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
      OFFSETS :: [4][2]i8 { {0, 1}, {1, 0}, {0, -1}, {-1, 0} }
      for step in OFFSETS {
        heuristic :: proc(n: Node) -> int {
          manhattan :: proc(loc1, loc2: Location) -> int {
            return cast(int)(math.abs(loc1.x - loc2.x) + math.abs(loc1.y - loc2.y))
          }

          // The maximum distance of any single location to its target.
          n_max := 0
          for i in 0..<n.num_locs {
            n_max = math.max(n_max, manhattan(n.locs[i], n.targets[i]))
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

  // For part 1 it looks like we can solve each robot independently.
  // Try plain Djikstra for the shortest paths.
  solve :: proc(grid: [][]u8) -> (int, int) {

    locs := make([dynamic]Location)
    defer delete(locs)

    targets := make([dynamic]Location)
    defer delete(targets)

    len1 := 0
    for row_idx in 0..<len(grid) {
      for col_idx in 0..<len(grid[row_idx]) {
        if grid[row_idx][col_idx] == '@' {
          len, target := bfs_p1(col_idx, row_idx, grid)
          len1 += len.?

          append(&locs, Location { cast(i8)col_idx, cast(i8)row_idx })
          append(&targets, target)
        }
      }
    }

    len2 := bfs_p2(locs[:], grid, &targets).?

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
