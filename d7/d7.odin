package d7

import "core:fmt"
import "core:math"
import "core:os"
import "core:strings"
import "core:strconv"
import "core:slice"
import "core:unicode"

run :: proc(data: []u8) -> (int, int) {

  Instruction_Type :: enum {
    AT,
    OFFSET,
    BETWEEN,
    EXTRAP
  }

  // Fat struct with all the data we'll need for all instruction types.
  // We'll map each label (string) to a numeric ID.
  Instruction :: struct {
    type: Instruction_Type,
    id: Maybe(int),
    x, y: Maybe(int),
    id1, id2: Maybe(int),
    sol_x, sol_y: Maybe(int) // The evaluation (once it's possible)
  }

  label_to_id := make(map[string]int)
  defer delete(label_to_id)

  s1 := string(data)
  s2 := strings.clone(s1)

  is_upper_string :: proc(s: string) -> bool {
    for c in s {
      if !unicode.is_alpha(c) do return false
      if unicode.is_lower(c) do return false
    }

    return true
  }

  // First pass: find all labels and map them to IDs.
  cur_id := 0
  for line in strings.split_lines_iterator(&s1) {
    tokens := strings.split(line, " ")
    defer delete(tokens)

    for tok in tokens {
      if is_upper_string(tok) && tok not_in label_to_id {
        label_to_id[tok] = cur_id
        cur_id += 1
      }
    }
  }

  fmt.println(label_to_id)

  instructions := make([dynamic]Instruction)
  defer delete(instructions)

  // Second pass: create the instructions.
  for line in strings.split_lines_iterator(&s2) {
    tokens := strings.split(line, " ")
    defer delete(tokens)

    if tokens[2] == "at" {
      i := Instruction{}
      i.type = .AT;
      i.id = label_to_id[tokens[0]]
      ords := strings.split(tokens[3], ",")
      defer delete(ords)

      // Already solved
      i.sol_x, _ = strconv.parse_int(ords[0])
      i.sol_y, _ = strconv.parse_int(ords[1])
      append(&instructions, i)
    }
    else if tokens[2] == "between" {
      i := Instruction{}
      i.type = .BETWEEN;
      i.id = label_to_id[tokens[0]]
      i.id1 = label_to_id[tokens[3]]
      i.id2 = label_to_id[tokens[5]]
      append(&instructions, i)

      // We can infer two extrapolation instructions.
      // A <-> B <-> C
      j := Instruction{}
      j.type = .EXTRAP;
      j.id = i.id1
      j.id1 = i.id // This is the pivot
      j.id2 = i.id2
      append(&instructions, j)

      k := Instruction{}
      k.type = .EXTRAP;
      k.id = i.id2
      k.id1 = i.id // This is the pivot
      k.id2 = i.id1
      append(&instructions, k)
    }
    else {
      assert(tokens[3] == "from")
      i := Instruction{}
      i.type = .OFFSET;
      i.id = label_to_id[tokens[0]]
      i.id1 = label_to_id[tokens[4]]
      ords := strings.split(tokens[2], ",")
      defer delete(ords)
      i.x, _ = strconv.parse_int(ords[0])
      i.y, _ = strconv.parse_int(ords[1])
      append(&instructions, i)

      // Can also offset in the other direction.
      j := Instruction{}
      j.type = .OFFSET;
      j.id = i.id1
      j.id1 = i.id
      j.x = -i.x.?
      j.y = -i.y.?
      append(&instructions, j)
    }
  }

//fmt.println(instructions)

  is_solved :: proc(i: Instruction) -> bool {
    return i.sol_x != nil && i.sol_y != nil
  }

  find_solved_instruction_for_id :: proc(id: int, instructions: []Instruction) -> Maybe(Instruction) {
    for i in instructions {
      if i.id == id && is_solved(i) do return i
    }

    return nil
  }

  solve :: proc(instructions: ^[dynamic]Instruction) {

    has_progress := true
    num_solved := 0
    for i in instructions {
      if is_solved(i) do num_solved += 1
    }

    for has_progress {
      has_progress = false
      for &i in instructions {
        // Is this guy already solved?
        if is_solved(i) do continue

        // Can we solve it now?
        switch i.type {
          case .AT: continue
          case .OFFSET: {
            // Requires the solution to `i.id1`.
            // Is this solved by any other instructions?
            j := find_solved_instruction_for_id(i.id1.?, instructions[:])
            if j != nil {
              i.sol_x = j.?.sol_x.? + i.x.?
              i.sol_y = j.?.sol_y.? + i.y.?
              num_solved += 1
              has_progress = true
              fmt.println("Solved:", i)
            }
          }
          case .BETWEEN: {
            j := find_solved_instruction_for_id(i.id1.?, instructions[:])
            k := find_solved_instruction_for_id(i.id2.?, instructions[:])

            if j != nil && k != nil {
              i.sol_x = (j.?.sol_x.? + k.?.sol_x.?) / 2
              i.sol_y = (j.?.sol_y.? + k.?.sol_y.?) / 2
              num_solved += 1
              has_progress = true
              fmt.println("Solved:", i)
            }
          }
          case .EXTRAP: {
            j := find_solved_instruction_for_id(i.id1.?, instructions[:])
            k := find_solved_instruction_for_id(i.id2.?, instructions[:])

            if j != nil && k != nil {
              i.sol_x = j.?.sol_x.? + (j.?.sol_x.? - k.?.sol_x.?)
              i.sol_y = j.?.sol_y.? + (j.?.sol_y.? - k.?.sol_y.?)
              num_solved += 1
              has_progress = true
              fmt.println("Solved:", i)
            }
          }
        }
      }
    }

    fmt.println("Solved", num_solved, "out of", len(instructions))
  }

  solve(&instructions)

  p1 := find_solved_instruction_for_id(label_to_id["SHOVEL"], instructions[:])
  assert(p1 != nil)
  fmt.println(p1)

  p2 := find_solved_instruction_for_id(label_to_id["X"], instructions[:])
  assert(p2 != nil)
  fmt.println(p2)

  return 0, 0
}
