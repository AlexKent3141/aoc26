package d5

import "core:fmt"
import "core:strings"
import "core:strconv"
import "core:slice"
import "core:container/avl"
import "core:testing"

import "../types"

run :: proc(data: []u8) -> (types.AOC_Return_Type, types.AOC_Return_Type) {

  Instruction_Type :: enum {
    Append,
    Multiply,
    Divide,
    Replace,
    Octal,
    Back
  }

  Instruction :: struct {
    type: Instruction_Type,
    d1, d2: u8
  }

  token_to_instruction :: proc(tok: string) -> Instruction {
    if len(tok) == 3      do return Instruction { .Append, tok[1] - '0', 0 }
    else if tok[1] == '*' do return Instruction { .Multiply, tok[2] - '0', 0 }
    else if tok[1] == '/' do return Instruction { .Divide, tok[2] - '0', 0 }
    else if tok[2] == '-' do return Instruction { .Replace, tok[1] - '0', tok[4] - '0' }
    else if tok[1] == 'o' do return Instruction { .Octal, 0, 0 }
    else if tok[1] == 'b' do return Instruction { .Back, 0, 0 }
    panic("Unexpected instruction format")
  }

  apply_instruction :: proc(val: int, i: Instruction) -> int {
    switch i.type {
      case .Append: return val * 10 + cast(int)i.d1
      case .Multiply: return val * cast(int)i.d1
      case .Divide: return val / cast(int)i.d1
      case .Replace: {
        if val == 0 && i.d1 == 0 do return cast(int)i.d2
        val := val
        power_of_10 := 1
        res := 0
        for val > 0 {
          lowest := val % 10
          val /= 10
          if lowest == cast(int)i.d1 {
            lowest = cast(int)i.d2
          }

          res += lowest * power_of_10
          power_of_10 *= 10
        }

        return res
      }
      case .Octal: {
        oct_str := fmt.aprintf("%o", val)
        oct, _ := strconv.parse_int(oct_str)
        return oct
      }
      case .Back: {
        return val / 10
      }
    }

    panic("Unexpected instruction")
  }

  Considered_At_Depth :: struct {
    val, lowest_depth: int
  }

  considered_at_depth_cmp := proc(a, b: Considered_At_Depth) -> slice.Ordering {
    return  slice.cmp(a.val, b.val)
  }

  generate :: proc(max_depth: int, instructions: []Instruction, current, depth: int, considered: ^avl.Tree(Considered_At_Depth)) {

    if depth >= max_depth do return

    for i in instructions {
      next := apply_instruction(current, i)
      if next > 9999 do continue

      next_entry := Considered_At_Depth { next, depth }

      node, inserted, _ := avl.find_or_insert(considered, next_entry)
      if !inserted {
        // If we've encountered this value before at a lower depth it can be skipped.
        if node^.value.lowest_depth <= depth {
          continue
        }

        node^.value.lowest_depth = depth
      }

      generate(max_depth, instructions, next, depth + 1, considered)
    }
  }

  // Only expect a single line of input.
  s := string(data)
  s = s[:len(s) - 1]

  tokens := strings.split(s, " ")
  defer delete(tokens)

  instructions := make([dynamic]Instruction)
  defer delete(instructions)

  for t in tokens {
    i := token_to_instruction(t)
    append(&instructions, i)
  }

  extract_from_considered :: proc(considered: ^avl.Tree(Considered_At_Depth)) -> int {
    total := 0

    it := avl.iterator(considered, avl.Direction.Forward)
    node, ok := avl.iterator_next(&it)
    for ok {
      total += node.value.val
      node, ok = avl.iterator_next(&it)
    }

    return total
  }

  considered: avl.Tree(Considered_At_Depth)
  avl.init_cmp(&considered, considered_at_depth_cmp)

  generate(3, instructions[:], 0, 0, &considered)

  p1 := extract_from_considered(&considered)

  // "Manually" destroy and reuse the `considered` tree.
  avl.destroy(&considered)

  // The depth here is kind of arbitrary, but it's more than sufficient for my input.
  generate(20, instructions[:], 0, 0, &considered)

  p2 := extract_from_considered(&considered)

  avl.destroy(&considered)

  return p1, p2
}

@(test)
test1 :: proc(t: ^testing.T) {
  input := `[9] [*9] [/2] [1->9] [oct] [bksp]`

  p1, p2 := run(transmute([]u8)input)

  assert(p1 == 4268)
  assert(p2 == 35332647)
}
