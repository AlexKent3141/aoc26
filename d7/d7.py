import re
import sys
import sympy as sp

if __name__ == '__main__':

  equations = []
  symbols = {}

  def get_coords(name):
    if name not in symbols:
      symbols[name] = (sp.Symbol(f'{name}x'), sp.Symbol(f'{name}y'))
    return symbols[name]

  input_file = sys.argv[1]
  with open(input_file) as f:
    lines = f.readlines()
    for line in lines:
      line = line.strip()
      tokens = re.split(r'\s*[ ,]\s*', line)
      print(tokens)

      # Parse the line and add the equations.
      if tokens[2] == "at":
        vx, vy = get_coords(tokens[0])
        equations.append(sp.Eq(vx, int(tokens[3])))
        equations.append(sp.Eq(vy, int(tokens[4])))

      elif tokens[4] == "from":
        v1x, v1y = get_coords(tokens[0])
        v2x, v2y = get_coords(tokens[5])
        equations.append(sp.Eq(v1x - int(tokens[2]), v2x))
        equations.append(sp.Eq(v1y - int(tokens[3]), v2y))

      elif tokens[2] == "between":
        v1x, v1y = get_coords(tokens[0])
        v2x, v2y = get_coords(tokens[3])
        v3x, v3y = get_coords(tokens[5])
        equations.append(sp.Eq((v2x + v3x) / 2, v1x))
        equations.append(sp.Eq((v2y + v3y) / 2, v1y))

      else:
        exit(-1)

  print(equations)

  unknowns = [coord for pair in symbols.values() for coord in pair]

  solution = sp.linsolve(equations, unknowns)
  print(solution)

  # Assume a single solution.
  values = next(iter(solution))
  for sym, val in zip(unknowns, values):
    print(f'{sym} = {val}')
