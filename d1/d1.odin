package d1

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"

main :: proc() {

  N :: 2000

  data := os.read_entire_file("input.txt", context.allocator) or_else
    panic("Input file not found")
  defer delete(data)

  s := string(data)

  counts := [N]int{}
  for line in strings.split_lines_iterator(&s) {
    val, ok := strconv.parse_int(line)
    if !ok do panic("Input not an integer")
    counts[val] += 1
  }

  counts1 := counts
  counts2 := counts

  m1 := slice.max_index(counts1[:])
  counts1[m1] = 0
  m2 := slice.max_index(counts1[:])
  counts1[m2] = 0
  m3 := slice.max_index(counts1[:])

  p1 := m1 * m2 * m3

  for &e in counts2 {
    if e == 0 do e = 1000
  }

  m1 = slice.min_index(counts2[:])
  counts2[m1] = 1000
  m2 = slice.min_index(counts2[:])
  counts2[m2] = 1000
  m3 = slice.min_index(counts2[:])

  p2 := m1 * m2 * m3

  fmt.println("P1:", p1, "P2:", p2)
}
