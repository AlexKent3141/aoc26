import subprocess
import time

# Run each day against my real input and measure time taken.
if __name__ == '__main__':
  overall_start = time.perf_counter()
  for d in range(1, 13):
    start = time.perf_counter()
    result = subprocess.run(["./aoc26", f"{d}", f"d{d}/my_input.txt"], capture_output=True, text=True)
    elapsed = time.perf_counter() - start

    tokens = result.stdout.split()
    print(f"Day {d}, Time {elapsed:4f} seconds, Result: {tokens[-2]}, {tokens[-1]}")

  overall_elapsed = time.perf_counter() - overall_start
  print(f"Overall time {overall_elapsed:4f} seconds")

