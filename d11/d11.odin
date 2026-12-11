package d11

import "core:fmt"
import "core:math"
import "core:os"
import "core:strings"
import "core:strconv"
import "core:slice"
import "core:unicode"

Instruction :: struct {
  // The operation.
  is_addition: bool,
  val: int,

  // Optional modifier.
  has_modifier: bool,
  is_greater: bool,
  modifier_val: int
}

do_instruction := proc(n: int, i: Instruction) -> int {
  n := n

  if i.has_modifier {
    if i.is_greater && n <= i.modifier_val do return n
    if !i.is_greater && n >= i.modifier_val do return n
  }

  if i.is_addition {
    n += i.val
  }
  else {
    n = i.val - n
  }

  return n
}

run :: proc(data: []u8) -> (int, int) {

  s := string(data)

  instructions := make([dynamic]Instruction)
  defer delete(instructions)

  for line in strings.split_lines_iterator(&s) {
    tokens := strings.split(line, "if")
    defer delete(tokens)

    instruction_str := tokens[0]
    instruction_tokens := strings.split(instruction_str, " ")
    defer delete(instruction_tokens)

    i := Instruction{}

    if instruction_tokens[3] == "+" {
      i.is_addition = true
      i.val, _ = strconv.parse_int(instruction_tokens[4])
    }
    else {
      i.is_addition = false
      i.val, _ = strconv.parse_int(instruction_tokens[2])
    }

    if len(tokens) > 1 {
      modifier_str := tokens[1]
      modifier_tokens := strings.split(modifier_str, " ")
      defer delete(modifier_tokens)

      i.has_modifier = true
      i.is_greater = modifier_tokens[2] == ">"
      i.modifier_val, _ = strconv.parse_int(modifier_tokens[3])
    }

    fmt.println(i)

    append(&instructions, i)
  }

  p1 := 2026
  for i in instructions {
    p1 = do_instruction(p1, i)
  }

  // Now instead find all ways to produce 2026 as the output.

  Interval :: struct {
    lower, upper: int
  }

  verify :: proc(n: int, instructions: []Instruction) {
    n := n
    for i in instructions {
      n = do_instruction(n, i)
    }
    fmt.println(n)

    assert(n == 2026)
  }

  // Intervals going back from [2026, 2026]
  current_intervals := make([dynamic]Interval)
  next_intervals := make([dynamic]Interval)
  defer {
    delete(current_intervals)
    delete(next_intervals)
  }

  append(&current_intervals, Interval { 2026, 2026 })

  idx := len(instructions) - 1
  for idx >= 0 {
    i := instructions[idx]
    fmt.println("Applying instruction:", i)

    // Apply this instruction in reverse and get the new intervals.
    for interval in current_intervals {
      if i.has_modifier {
        // Invert the condition first.
        applied := interval
        
        if i.is_addition {
          applied.lower -= i.val
          applied.upper -= i.val
        }
        else {
          applied.lower = i.val - applied.lower
          applied.upper = i.val - applied.upper

          tmp := applied.lower
          applied.lower = applied.upper
          applied.upper = tmp
        }

        // We get a new interval for the subset of `applied` which the condition
        // applies to.
        if i.is_greater {
          if applied.upper >= i.modifier_val {
            append(&next_intervals,
                   Interval { max(applied.lower, i.modifier_val + 1), applied.upper })
          }
        }
        else {
          if applied.lower <= i.modifier_val {
            append(&next_intervals,
                   Interval { applied.lower, min(applied.upper, i.modifier_val - 1) })
          }
        }

      //if len(next_intervals) > 0 {
      //  back := next_intervals[len(next_intervals) - 1]
      //  verify(back.lower, instructions[idx:])
      //  verify(back.upper, instructions[idx:])
      //}

        // If the condition is false then we fall through.
        if i.is_greater {
          if interval.lower <= i.modifier_val {
            append(&next_intervals,
                   Interval { interval.lower, min(interval.upper, i.modifier_val) })
          }
        }
        else {
          if interval.upper >= i.modifier_val {
            append(&next_intervals,
                   Interval { max(interval.lower, i.modifier_val), interval.upper })
          }
        }
      }
      else {
        next := interval
        if i.is_addition {
          next.lower -= i.val
          next.upper -= i.val
        }
        else {
          next.lower = i.val - next.lower
          next.upper = i.val - next.upper

          tmp := next.lower
          next.lower = next.upper
          next.upper = tmp
        }

        append(&next_intervals, next)
      }
    }

    // Swap intervals.
    clear(&current_intervals)

    // Merge the next intervals and store in current.
    slice.sort_by_cmp(next_intervals[:], proc(a, b: Interval) -> slice.Ordering {
      return slice.cmp(a.lower, b.lower)
    })

    current_interval := next_intervals[0]
    for interval in next_intervals[1:] {
      if interval.lower > current_interval.upper + 1 {
        // Disjoint interval.
        append(&current_intervals, current_interval)
        current_interval = interval
      }
      else {
        current_interval.upper = max(current_interval.upper, interval.upper)
      }
    }

    append(&current_intervals, current_interval)

    clear(&next_intervals)

    idx -= 1
  }

  p2 := 0
  for interval in current_intervals {
    p2 += (interval.upper - interval.lower + 1)
  }

  return p1, p2
}
