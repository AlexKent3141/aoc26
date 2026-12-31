package d7

import "core:fmt"
import "core:strings"
import "core:strconv"
import "core:slice"
import "core:unicode"

import "../types"

run :: proc(data: []u8) -> (types.AOC_Return_Type, types.AOC_Return_Type) {

  s1 := string(data)

  data2 := slice.clone(data[:])
  defer delete(data2)

  s2 := string(data2)

  is_upper_string :: proc(s: string) -> bool {
    for c in s {
      if !unicode.is_alpha(c) do return false
      if unicode.is_lower(c) do return false
    }

    return true
  }

  // First pass: find all labels and map them to IDs.
  // For each label there are x & y components to consider separately.
  Symbol :: struct {
    label: string,
    ordinate: u8
  }

  symbols := make([dynamic]Symbol)
  defer delete(symbols)

  symbol_to_idx :: proc(symbols: []Symbol, s: Symbol) -> Maybe(int) {
    idx, found := slice.linear_search(symbols[:], s)
    if !found do return nil
    return idx
  }

  for line in strings.split_lines_iterator(&s1) {
    tokens := strings.split(line, " ")
    defer delete(tokens)

    for tok in tokens {
      if is_upper_string(tok) {
        s1 := Symbol { tok, 'x' }
        if symbol_to_idx(symbols[:], s1) == nil do append(&symbols, s1)

        s2 := Symbol { tok, 'y' }
        if symbol_to_idx(symbols[:], s2) == nil do append(&symbols, s2)
      }
    }
  }

  grid_size := len(symbols)

  // Wrap up a row in the system of linear equations we're working with.
  Row :: struct {
    data: []f32,
    target: f32,
    length: int
  }

  Entry :: struct {
    col_idx: int,
    value: int
  }

  // Initialise a new row with the given target and ones in the specified columns.
  make_row :: proc(num_cols: int, target: int, entries: ..Entry) -> Row {
    r := Row{
      data = make([]f32, num_cols),
      length = num_cols,
      target = cast(f32)target
    }

    for e in entries {
      r.data[e.col_idx] = cast(f32)e.value
    }

    return r
  }

  rows := make([dynamic]Row)
  defer {
    for &r in rows do delete(r.data)
    delete(rows)
  }

  // Second pass: create the equation rows.
  for line in strings.split_lines_iterator(&s2) {
    tokens := strings.split(line, " ")
    defer delete(tokens)

    if tokens[2] == "at" {
      ords := strings.split(tokens[3], ",")
      defer delete(ords)

      vx_idx := symbol_to_idx(symbols[:], Symbol { tokens[0], 'x' })
      vy_idx := symbol_to_idx(symbols[:], Symbol { tokens[0], 'y' })

      // Two new rows for the system.
      target_x, _ := strconv.parse_int(ords[0])
      rx := make_row(grid_size, target_x, {vx_idx.?, 1})
      append(&rows, rx)

      target_y, _ := strconv.parse_int(ords[1])
      ry := make_row(grid_size, target_y, {vy_idx.?, 1})
      append(&rows, ry)
    }
    else if tokens[3] == "from" {
      ords := strings.split(tokens[2], ",")
      defer delete(ords)

      v1x_idx := symbol_to_idx(symbols[:], Symbol { tokens[0], 'x' })
      v1y_idx := symbol_to_idx(symbols[:], Symbol { tokens[0], 'y' })
      v2x_idx := symbol_to_idx(symbols[:], Symbol { tokens[4], 'x' })
      v2y_idx := symbol_to_idx(symbols[:], Symbol { tokens[4], 'y' })

      // Two new rows for the system.
      target_x, _ := strconv.parse_int(ords[0])
      rx := make_row(grid_size, target_x, {v1x_idx.?, 1}, {v2x_idx.?, -1})
      append(&rows, rx)

      target_y, _ := strconv.parse_int(ords[1])
      ry := make_row(grid_size, target_y, {v1y_idx.?, 1}, {v2y_idx.?, -1})
      append(&rows, ry)
    }
    else if tokens[2] == "between" {
      v1x_idx := symbol_to_idx(symbols[:], Symbol { tokens[0], 'x' })
      v1y_idx := symbol_to_idx(symbols[:], Symbol { tokens[0], 'y' })
      v2x_idx := symbol_to_idx(symbols[:], Symbol { tokens[3], 'x' })
      v2y_idx := symbol_to_idx(symbols[:], Symbol { tokens[3], 'y' })
      v3x_idx := symbol_to_idx(symbols[:], Symbol { tokens[5], 'x' })
      v3y_idx := symbol_to_idx(symbols[:], Symbol { tokens[5], 'y' })

      // Two new rows for the system.
      // v1x = 0.5 * (v2x + v3x)
      // v2x + v3x - 2 * v1x = 0
      rx := make_row(grid_size, 0, {v2x_idx.?, 1}, {v3x_idx.?, 1}, {v1x_idx.?, -2})
      append(&rows, rx)

      ry := make_row(grid_size, 0, {v2y_idx.?, 1}, {v3y_idx.?, 1}, {v1y_idx.?, -2})
      append(&rows, ry)
    }
  }

  inplace_gaussian_elimination :: proc(rows: []Row, results: ^[]f32) {
    num_cols := rows[0].length
    num_rows := len(rows)
    pivot_row := 0

    for col in 0..<num_cols {
      swap_idx: Maybe(int) = nil
      for r in pivot_row..<num_rows {
        // Is the target col occupied?
        if rows[r].data[col] != 0 {
          swap_idx = r
          break
        }
      }

      if swap_idx == nil {
        continue
      }

      if swap_idx.? != pivot_row {
        rows[pivot_row], rows[swap_idx.?] = rows[swap_idx.?], rows[pivot_row]
      }

      // Normalise the pivot row.
      coefficient := rows[pivot_row].data[col]
      assert(coefficient != 0)
      for &c in rows[pivot_row].data {
        c /= coefficient
      }

      rows[pivot_row].target /= coefficient

      // Now subtract the required multiple from all other rows.
      for &row, i in rows {
        if i == pivot_row do continue
        if row.data[col] == 0 do continue

        mul := row.data[col]
        for c in 0..<len(row.data) {
          row.data[c] -= mul * rows[pivot_row].data[c]
        }

        row.target -= mul * rows[pivot_row].target
      }

      pivot_row += 1
    }

    // Should now be in reduced row echelon form.
    // The system is underdetermined, so some rows still contain > 1 non-zero entry.
    // We can just stick to the rows with a single value.
    for r in rows {
      // Can this row be resolved?
      num_remaining := 0
      remaining_coefficient_idx: Maybe(int) = nil
      for coefficient, i in r.data {
        if coefficient != 0 {
          num_remaining += 1
          remaining_coefficient_idx = i
        }
      }

      if num_remaining != 1 do continue // Underdetermined

      val := r.target / r.data[remaining_coefficient_idx.?]

      results[remaining_coefficient_idx.?] = val
    }
  }

  results := make([]f32, len(symbols))
  defer delete(results)

  inplace_gaussian_elimination(rows[:], &results)

  // Look up SHOVEL.
  sx := Symbol{"SHOVEL", 'x'}
  idx := symbol_to_idx(symbols[:], sx).?

  p1 := fmt.aprintf("%d,%d", cast(int)results[idx], cast(int)results[idx + 1])

  // Look up X.
  sx = Symbol{"X", 'x'}
  idx = symbol_to_idx(symbols[:], sx).?

  p2 := fmt.aprintf("%d,%d", cast(int)results[idx], cast(int)results[idx + 1])

  return p1, p2
}
