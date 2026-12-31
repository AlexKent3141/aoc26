package d2

import "core:slice"

import "../types"

run :: proc(data: []u8) -> (types.AOC_Return_Type, types.AOC_Return_Type) {

  // Prune the trailing '\n'.
  data := data
  data = data[:len(data) - 1]

  // Create a letter to index map.
  letter_to_index := ['z']int{}
  options := "roygbv"
  for o, i in options do letter_to_index[o] = i

  dist :: proc(c1, c2: u8, to_index: $T) -> int {
    i1 := to_index[c1]
    i2 := to_index[c2]

    if i2 > i1 do return i2 - i1
    return 6 - i1 + i2
  }

  path_len :: proc(s: []u8, to_index: $T) -> int {
    total := 0
    prev := u8('r')
    for c in s {
      total += dist(prev, c, to_index)
      prev = c
    }

    return total
  }

  p1 := path_len(data, letter_to_index)

  // We need 'r' to happen at the start, and then the remaining characters in reverse
  // index order.
  // This function mutates the elements of the original `data` slice.
  slice.sort_by_cmp_with_data(
    data, proc(a, b: u8, to_index_ptr: rawptr) -> slice.Ordering {

    if a == b do return .Equal
    if a == 'r' do return .Less
    if b == 'r' do return .Greater

    to_index := cast(^['z']int)to_index_ptr
    i1 := to_index[a]
    i2 := to_index[b]
    return .Greater if i1 < i2 else .Less
  }, &letter_to_index)

  p2 := path_len(data, letter_to_index)

  return p1, p2
}
