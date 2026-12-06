package d6

import "core:fmt"
import "core:math"
import "core:os"
import "core:strings"
import "core:strconv"
import "core:slice"

run :: proc(data: []u8) -> (int, int) {

  s := string(data)

  Connection :: struct {
    id: int,
    num_connections: int,
    connection_ids: [4]int,
    x, y: Maybe(int)
  }

  conns := make([]Connection, 10000)

  encountered_ids := make([dynamic]int)

  for line in strings.split_lines_iterator(&s) {
    // Create the connections for this line.
    bytes_used: int
    id, _ := strconv.parse_int(line, 10, &bytes_used)

    append(&encountered_ids, id)

    source := &conns[id]
    source^.id = id

    remaining := line[bytes_used + 1:]

    tokens := strings.split(remaining, ",")
    defer delete(tokens)

    for tok in tokens {
      target_id, _ := strconv.parse_int(tok)
      append(&encountered_ids, target_id)

      target := &conns[target_id]
      target^.id = target_id

      source.connection_ids[source.num_connections] = target_id
      source.num_connections += 1

      target.connection_ids[target.num_connections] = id
      target.num_connections += 1
    }
  }

  // How many unique IDs are there? Feeds into the grid size.
  slice.sort(encountered_ids[:])
  u := slice.unique(encountered_ids[:])
  grid_size := len(u)
  grid_side := cast(int)math.sqrt_f32(cast(f32)grid_size)

  // Fill in the locations of the connections on the grid.
  // Algorithm idea:
  // 1). Assign a corner
  // 2). Fill in the two adjacent sides (3 connections, one of them will link up)
  // 3). Now we can just keep filling in locations with two connections that link
  corner_conn: ^Connection
  for &conn in conns {
    if conn.num_connections == 2 {
      corner_conn = &conn
      break
    }
  }

  corner_conn^.x = 0
  corner_conn^.y = 0

  // Edges
  current := corner_conn^.connection_ids[0] // This will be the "right" direction
  cur_x := 1
  for {
    side_conn := &conns[current]
    side_conn.y = 0
    side_conn.x = cur_x
    cur_x += 1
    if side_conn^.num_connections == 2 do break

    // Find the connection of side_loc which has < 4 connections and isn't where
    // we came from.
    for id in side_conn^.connection_ids[0:side_conn^.num_connections] {
      if conns[id].x != nil do continue
      if conns[id].num_connections == 4 do continue

      current = id
      break
    }
  }

  current = corner_conn^.connection_ids[1] // This will be the "down" direction
  cur_y := 1
  for {
    side_conn := &conns[current]
    side_conn.x = 0
    side_conn.y = cur_y
    cur_y += 1
    if side_conn^.num_connections == 2 do break

    // Find the connection of side_loc which has < 4 connections and isn't where
    // we came from.
    for id in side_conn^.connection_ids[0:side_conn^.num_connections] {
      if conns[id].x != nil do continue
      if conns[id].num_connections == 4 do continue

      current = id
      break
    }
  }

  // Fill in the rest iteratively
  change := true
  for change {
    change = false
    for &conn in conns {
      if conn.x != nil do continue

      // Does this conn have exactly two filled in neighbours?
      num_filled := 0
      neighbour_above: Maybe(Connection)

      for id in conn.connection_ids[0:conn.num_connections] {
        if conns[id].x == nil do continue

        num_filled += 1
        if neighbour_above == nil {
          neighbour_above = conns[id]
        }

        if conns[id].y.? < neighbour_above.?.y.? {
          neighbour_above = conns[id]
        }
      }

      if num_filled == 2 {
        conn.x = neighbour_above.?.x
        conn.y = neighbour_above.?.y.? + 1
        change = true
      }
    }
  }

  // Find the middle loc.
  p1: int
  mid_side := grid_side / 2
  for c in conns {
    if c.x == mid_side && c.y == mid_side {
      p1 = c.id
      break
    }
  }

  find_conn_with_id := proc(id: int, conns: []Connection) -> ^Connection {
    for &conn in conns {
      if conn.id == id do return &conn
    }

    panic("Connection not found")
  }

  // Looks like for P2, for my input, the steps:
  // 1) reflect in x
  // 2) reflect in y
  // 3) offset
  // Will give the correct coordinates.

  flip_x :: proc(conns: []Connection, grid_side: int) {
    for &conn in conns {
      if conn.x == nil do continue
      conn.x = grid_side - 1 - conn.x.?
    }
  }

  flip_y :: proc(conns: []Connection, grid_side: int) {
    for &conn in conns {
      if conn.x == nil do continue
      conn.y = grid_side - 1 - conn.y.?
    }
  }

  offset :: proc(conns: []Connection, dx, dy, grid_side: int) {
    for &conn in conns {
      if conn.x == nil do continue
      conn.x = conn.x.? + dx
      conn.y = conn.y.? + dy
    }
  }

  flip_x(conns, grid_side)
  flip_y(conns, grid_side)
  offset(conns, 20, 26, grid_side)

  c1 := find_conn_with_id(1, conns[:])
  c2 := find_conn_with_id(2, conns[:])
  c3 := find_conn_with_id(3, conns[:])
  c2026 := find_conn_with_id(2026, conns[:])

//fmt.println(c1.x.?, c1.y.?)
//fmt.println(c2.x.?, c2.y.?)
//fmt.println(c3.x.?, c3.y.?)
//fmt.println(c2026.x.?, c2026.y.?)

  p2 := fmt.aprintf("%d,%d", c2026.x, c2026.y)
  defer delete(p2)

  fmt.println("P2:", p2)

  return p1, 0
}
