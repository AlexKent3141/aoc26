package d8

import "core:fmt"
import "core:strings"
import "core:strconv"

import "../types"

run :: proc(data: []u8) -> (types.AOC_Return_Type, types.AOC_Return_Type) {

  s := string(data)

  pass_seed: string
  pass_start, pass_length: int

  line_index := 0
  for line in strings.split_lines_iterator(&s) {
    tokens := strings.split(line, " ")
    defer delete(tokens)

    if line_index == 0 {
      pass_seed = strings.clone(tokens[1])
    }
    else if line_index == 1 {
      pass_start, _ = strconv.parse_int(tokens[2])
    }
    else {
      pass_length, _ = strconv.parse_int(tokens[2])
    }

    line_index += 1
  }

  find_original_index :: proc(seed: string, target_index: int) -> int {
    str_len := len(seed)
    step := 0
    for str_len < target_index {
      step += 1
      str_len += step
    }

    start_index_in_final_window := target_index - (str_len - step)
    reversed := step - start_index_in_final_window 

    return step + reversed
  }

  construct_password :: proc(seed: string, window_start, window_len: int, builder: ^strings.Builder) {
    for i in window_start..<window_start + window_len {
      // Find the corresponding index in the seed.
      current_idx := i
      for current_idx > len(seed) {
        current_idx = find_original_index(seed, current_idx)
      }

      strings.write_rune(builder, cast(rune)seed[current_idx - 1])
    }
  }

  builder := strings.Builder{}
  _, err := strings.builder_init(&builder)
  assert(err == nil)
  defer strings.builder_destroy(&builder)

  construct_password(pass_seed, pass_start, pass_length, &builder)

  p1 := strings.clone(strings.to_string(builder))

  actual_pass_start := 100000000000000 + pass_start

  strings.builder_reset(&builder)
  construct_password(pass_seed, actual_pass_start, pass_length, &builder)

  p2 := strings.clone(strings.to_string(builder))

  return p1, p2
}
