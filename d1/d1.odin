package d1

import "core:slice"
import "core:strconv"
import "core:strings"
import "core:testing"

import "../types"

run :: proc(data: []u8) -> (types.AOC_Return_Type, types.AOC_Return_Type) {

  s := string(data)

  vals := make([dynamic]int)
  defer delete(vals)

  for line in strings.split_lines_iterator(&s) {
    val, ok := strconv.parse_int(line)
    if !ok do panic("Input not an integer")
    append(&vals, val)
  }

  max_element := slice.max(vals[:])

  counts := make([]int, max_element + 1)
  defer delete(counts)

  for val in vals do counts[val] += 1

  counts1 := counts
  counts2 := counts

  m1 := slice.max_index(counts1[:])
  counts1[m1] = 0
  m2 := slice.max_index(counts1[:])
  counts1[m2] = 0
  m3 := slice.max_index(counts1[:])

  p1 := m1 * m2 * m3

  for &e in counts2 {
    if e == 0 do e = max_element
  }

  m1 = slice.min_index(counts2[:])
  counts2[m1] = max_element
  m2 = slice.min_index(counts2[:])
  counts2[m2] = max_element
  m3 = slice.min_index(counts2[:])

  p2 := m1 * m2 * m3

  return p1, p2
}

@(test)
test1 :: proc(t: ^testing.T) {
  input := `57
57
55
57
76
78
57
45
43
78
43
76
43
78
57
45
57
76
43
43
76
`
  p1, p2 := run(transmute([]u8)input)
  assert(p1 == 186276)
  assert(p2 == 193050)
}
