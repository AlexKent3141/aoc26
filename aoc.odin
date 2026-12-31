package aoc

import "core:fmt"
import "core:os"
import "core:strconv"

import "types"

import "d1"
import "d2"
import "d3"
import "d4"
import "d5"
import "d6"
import "d7"
import "d8"
import "d9"
import "d10"
import "d11"
import "d12"

// The main dispatcher for problem days.
// Arguments:
// 1. day number
// 2. input file
main :: proc() {
  if len(os.args) < 3 do panic("Not enough args")

  day, ok := strconv.parse_int(os.args[1])
  if !ok do panic("Day number must be an integer")

  input_file_path := os.args[2]
  data := os.read_entire_file(input_file_path, context.allocator) or_else
    panic("Input file not found")
  defer delete(data)

  Run_Proc :: proc(data: []u8) -> (types.AOC_Return_Type, types.AOC_Return_Type)
  callbacks := [?]Run_Proc { {}, d1.run, d2.run, d3.run, d4.run, d5.run, d6.run, d7.run, d8.run, d9.run, d10.run, d11.run, d12.run }

  p1, p2 := callbacks[day](data)
  fmt.println(p1, p2)
}
