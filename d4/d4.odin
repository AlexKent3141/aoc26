package d4

import "core:strings"
import "core:testing"

import "../types"

run :: proc(data: []u8) -> (types.AOC_Return_Type, types.AOC_Return_Type) {

  is_possible_in_n :: proc(s: string, n: int) -> bool {
    for i in 0..<n {
      // Check whether this value is consistent across the whole range of `s`.
      non_question_option: Maybe(u8) = nil
      for k in 0..=len(s) / n {
        loc := i + k * n
        if loc >= len(s) do break

        if s[loc] == '?' do continue

        if non_question_option != nil && s[loc] != non_question_option {
          // Contradiction
          return false
        }

        non_question_option = s[loc]
      }
    }

    return true
  }

  find_min_instructions :: proc(s: string) -> int {
    count := 1
    for !is_possible_in_n(s, count) do count += 1
    return count
  }

  s := string(data)

  p1 := 0

  overall := make([dynamic]u8)
  defer delete(overall)

  for line in strings.split_lines_iterator(&s) {
    p1 += find_min_instructions(line)
    append(&overall, line)
  }

  p2 := find_min_instructions(string(overall[:]))

  return p1, p2
}

@(test)
test1 :: proc(t: ^testing.T) {
  input := `rgbrgbrgbr`
  p1, _ := run(transmute([]u8)input)
  assert(p1 == 3)
}

@(test)
test2 :: proc(t: ^testing.T) {
  input := `?rv`
  p1, _ := run(transmute([]u8)input)
  assert(p1 == 2)
}

@(test)
test3 :: proc(t: ^testing.T) {
  input := `
rro??
?g
?g???
??r?????
??g?
??
yy?v?o
???v
b?g??
?y??v?or
????r?o
??
?????
?r??v?r
`
  _, p2 := run(transmute([]u8)input)
  assert(p2 == 16)
}
