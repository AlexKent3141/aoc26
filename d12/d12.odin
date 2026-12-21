package d12

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strings"
import "core:testing"
import "core:container/queue"
import pq "core:container/priority_queue"
import "core:container/avl"

run :: proc(data: []u8) -> (int, int) {

  Room :: struct {
    id: u8,
    n: int,
    recursive: [dynamic][]u8,
    mundane: [dynamic][]u8
  }

  print_room :: proc(r: Room) {
    fmt.println("Room:", cast(rune)r.id)
    fmt.println()
    for row in r.recursive do fmt.println(string(row))
    fmt.println()
    for row in r.mundane do fmt.println(string(row))
  }

  s := string(data)

  rooms := make([dynamic]Room)
  defer delete(rooms)

  Parser_State :: enum {
    ROOM,
    RECURSIVE,
    MUNDANE
  }

  state := Parser_State.ROOM
  grid_line_idx := 0
  room_side: Maybe(int)

  current_room := Room {}
  current_room.recursive = make([dynamic][]u8)
  current_room.mundane = make([dynamic][]u8)

  for line in strings.split_lines_iterator(&s) {
    if len(line) < 2 do continue

    if state == .ROOM {
      assert(line[0] == 'R')
      current_room.id = line[6]
      state = .RECURSIVE
    }
    else if state == .RECURSIVE {
      if room_side == nil do room_side = len(line)

      current_room.n = room_side.?
      append(&current_room.recursive, transmute([]u8)line)

      grid_line_idx += 1

      if grid_line_idx == room_side.? {
        state = .MUNDANE
        grid_line_idx = 0
      }
    }
    else if state == .MUNDANE {
      append(&current_room.mundane, transmute([]u8)line)

      grid_line_idx += 1

      if grid_line_idx == room_side.? {

        append(&rooms, current_room)

        current_room = Room {}
        current_room.recursive = make([dynamic][]u8)
        current_room.mundane = make([dynamic][]u8)

        state = .ROOM
        grid_line_idx = 0
      }
    }
  }

  defer {
    for &r in rooms {
      delete(r.recursive)
      delete(r.mundane)
    }
  }

  print_room(rooms[len(rooms)-1])
  fmt.println(len(rooms))

  // Data structures:
  // * I think each mundane grid should be a single node, where we store the
  //   minimal distances from each entry point to each exit point.
  // * Due to the layout of the grids, it seems like we can only every enter/exit
  //   from one location on each side, significantly simplifying the problem.
  // * We can recursively expand each character to the required depth, caching
  //   the path distances at each step.

  // Re-work: having trouble keeping entrance + exit + distances intact.
  // Better idea: switch it up so that the edges between each block (and on the edge)
  // become the nodes.
  // This should make things unambiguous.

  Side :: enum {
    LEFT,
    RIGHT,
    TOP,
    BOTTOM
  }

  calculate_distance :: proc(grid: [][]u8, source_side: Side, start_x, start_y: int, target_side: Side, end_x, end_y: int, w: map[u8]matrix[4, 4]int) -> int {

    // In the new scheme each node (location + side) has 6 neighbours.
    //     |           |           |
    //  --- ---  n  --- ---  n  --- ---
    //     |           |           |
    //      
    //     n     L     E     L     n
    //      
    //     |           |           |
    //  --- ---  n  --- ---  n  --- ---
    //     |           |           |

    Location :: struct {
      x, y: int,
      side: Side
    }

    get_neighbours :: proc(side: Side, x, y: int, grid: [][]u8) -> ([6]Location, int) {
      i := 0
      neighbours: [6]Location

      if side == Side.LEFT || side == Side.RIGHT {
        x := x
        x = side == Side.LEFT ? x - 1 : x // The left location
        if x >= 0 {
          // Consider 3 left neighbours
          neighbours[i] = Location { x, y, Side.TOP }
          i += 1
          neighbours[i] = Location { x, y, Side.LEFT}
          i += 1
          neighbours[i] = Location { x, y, Side.BOTTOM}
          i += 1
        }
        if x < len(grid) - 1 {
          // Consider 3 right neighbours
          neighbours[i] = Location { x + 1, y, Side.TOP }
          i += 1
          neighbours[i] = Location { x + 1, y, Side.RIGHT}
          i += 1
          neighbours[i] = Location { x + 1, y, Side.BOTTOM}
          i += 1
        }
      }
      else {
        y := y
        y = side == Side.TOP ? y - 1 : y // The top location
        if y >= 0 {
          // Consider 3 top neighbours
          neighbours[i] = Location { x, y, Side.TOP }
          i += 1
          neighbours[i] = Location { x, y, Side.LEFT}
          i += 1
          neighbours[i] = Location { x, y, Side.RIGHT}
          i += 1
        }
        if y < len(grid) - 1 {
          // Consider 3 bottom neighbours
          neighbours[i] = Location { x, y + 1, Side.BOTTOM}
          i += 1
          neighbours[i] = Location { x, y + 1, Side.LEFT}
          i += 1
          neighbours[i] = Location { x, y + 1, Side.RIGHT}
          i += 1
        }
      }

      return neighbours, i 
    }

    Path_Node :: struct {
      x, y: int,
      p: u8
    }

    Node :: struct {
      side: Side,
      x, y: int,
      distance: int,
      path: [dynamic]Path_Node
    }

    todo: pq.Priority_Queue(Node)
    pq.init(
      pq = &todo,
      less = proc(n1, n2: Node) -> bool {
        return n1.distance < n2.distance
      },
      swap = pq.default_swap_proc(Node)
    )

    defer pq.destroy(&todo)

    pq.push(&todo, Node { source_side, start_x, start_y, 0, make([dynamic]Path_Node) })

    considered: queue.Queue(Node)

    // Custom lookup which handles duplicate nodes i.e. left of one
    // Node == right of another.
    done: avl.Tree(Node)
    avl.init_cmp(&done, proc(n1, n2: Node) -> slice.Ordering {
      // Canonical side form: if left shift x so it's right etc.
      n1 := n1
      n2 := n2

      if n1.side == Side.LEFT {
        n1.side = Side.RIGHT
        n1.x -= 1
      }
      if n2.side == Side.LEFT {
        n2.side = Side.RIGHT
        n2.x -= 1
      }
      if n1.side == Side.TOP {
        n1.side = Side.BOTTOM 
        n1.y -= 1
      }
      if n2.side == Side.TOP {
        n2.side = Side.BOTTOM 
        n2.y -= 1
      }

      if n1.side != n2.side do return slice.cmp(n1.side, n2.side)
      if n1.x != n2.x do return slice.cmp(n1.x, n2.x)
      return slice.cmp(n1.y, n2.y)
    })

    defer avl.destroy(&done)

    for pq.len(todo) > 0 {
      current := pq.pop(&todo)
    //fmt.println("Considering:", current)
      if current.side == target_side && current.x == end_x && current.y == end_y {
        fmt.println("Path for", grid, ":", current.path)
        return current.distance
      }

      neighbours, count := get_neighbours(current.side, current.x, current.y, grid)
      for n in neighbours[:count] {

        c := grid[n.y][n.x]

        if c == '#' do continue

        // For the distance calculation, we need the source side to be from the
        // perspective of the same grid location.
        REMAP_SIDE := [4]Side { Side.RIGHT, Side.LEFT, Side.BOTTOM, Side.TOP }

        source_side := current.side
        if n.x != current.x || n.y != current.y {
          source_side = REMAP_SIDE[current.side]
        }

        dist := w[c][source_side][n.side]
        if dist < 0 do continue

        next := current
        next.side = n.side
        next.x = n.x
        next.y = n.y
        next.distance = current.distance + dist// + 1

        next_path := make([dynamic]Path_Node)
        for p in current.path do append(&next_path, p)
        append(&next_path, Path_Node { n.x, n.y, c })

        next.path = next_path

        _, inserted, _ := avl.find_or_insert(&done, next)
        if !inserted do continue

        pq.push(&todo, next)
      }
    }

    fmt.println("No path for:", grid, source_side, target_side)

    return -1
  }

  calculate_grid_distances :: proc(grid: [][]u8, w: map[u8]matrix[4, 4]int) -> matrix[4, 4]int {
    distances: matrix[4, 4]int

    grid_side := len(grid)
    mid_side := grid_side / 2

    distances[Side.LEFT][Side.RIGHT] = calculate_distance(grid, Side.LEFT, 0, mid_side, Side.RIGHT, grid_side - 1, mid_side, w)
    distances[Side.RIGHT][Side.LEFT] = distances[Side.LEFT][Side.RIGHT]

    distances[Side.LEFT][Side.TOP] = calculate_distance(grid, Side.LEFT, 0, mid_side, Side.TOP, mid_side, 0, w)
    distances[Side.TOP][Side.LEFT] = distances[Side.LEFT][Side.TOP]

    distances[Side.LEFT][Side.BOTTOM] = calculate_distance(grid, Side.LEFT, 0, mid_side, Side.BOTTOM, mid_side, grid_side - 1, w)
    distances[Side.BOTTOM][Side.LEFT] = distances[Side.LEFT][Side.BOTTOM]

    distances[Side.TOP][Side.BOTTOM] = calculate_distance(grid, Side.TOP, mid_side, 0, Side.BOTTOM, mid_side, grid_side - 1, w)
    distances[Side.BOTTOM][Side.TOP] = distances[Side.TOP][Side.BOTTOM]

    distances[Side.TOP][Side.RIGHT] = calculate_distance(grid, Side.TOP, mid_side, 0, Side.RIGHT, grid_side - 1, mid_side, w)
    distances[Side.RIGHT][Side.TOP] = distances[Side.TOP][Side.RIGHT]

    distances[Side.BOTTOM][Side.RIGHT] = calculate_distance(grid, Side.BOTTOM, mid_side, grid_side - 1, Side.RIGHT, grid_side - 1, mid_side, w)
    distances[Side.RIGHT][Side.BOTTOM] = distances[Side.BOTTOM][Side.RIGHT]
return distances
  }

  // Create a weight map which we can update as more depth is added.
  // Note: these are traversal costs to get across the location.
  weights: [2]map[u8]matrix[4, 4]int
  for &w in weights do w = make(map[u8]matrix[4, 4]int)

  defer {
    for &w in weights do delete(w)
  }

  weights[0]['.'] = {
    0, 1, 1, 1,
    1, 0, 1, 1,
    1, 1, 0, 1,
    1, 1, 1, 0
  }

  mundane_distances := make([dynamic]matrix[4, 4]int)
  defer delete(mundane_distances)

  for r in rooms {
    append(&mundane_distances, calculate_grid_distances(r.mundane[:], weights[0]))
  }

  fmt.println(mundane_distances)

  // Now for each room, let's try calculating the distances with one level of recursion.
  // Update the location weights.
  for r, i in rooms {
    weights[0][r.id] = mundane_distances[i]
  }

  fmt.println("Before expansion")
  fmt.println(weights[0])
  fmt.println()
  fmt.println()

  num_recursive_steps := 9

  prev_map_idx := 0

  for i in 0..<num_recursive_steps {
    for r in rooms {
      w := calculate_grid_distances(r.recursive[:], weights[prev_map_idx])
      weights[1 - prev_map_idx][r.id] = w
    }

    prev_map_idx = 1 - prev_map_idx
  }

  fmt.println("After expansion")
  fmt.println(weights)

  p1 := weights[prev_map_idx]['T'][Side.LEFT][Side.RIGHT] - 1

  return p1, 0
}
