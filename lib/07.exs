require Zee3
alias Zee3.StdLib.Sort

input_regex =
  ~r/^(\w+) is ((at) (\d+),(\d+)|([+-]\d+),([+-]\d+) (from) (\w+)|(between) (\w+) and (\w+))$/

{:ok, solver} = Zee3.start_solver()

get_var = fn map, var_name ->
  case Map.get(map, var_name) do
    nil ->
      x_name = "#{var_name}_x"
      var_x = Zee3.Smt2.symbol(x_name)
      Zee3.declare_const(solver, x_name, Sort.real())

      y_name = "#{var_name}_y"
      var_y = Zee3.Smt2.symbol(y_name)
      Zee3.declare_const(solver, y_name, Sort.real())

      {Map.put(map, var_name, {var_x, var_y}), var_x, var_y}

    {var_x, var_y} ->
      {map, var_x, var_y}
  end
end

File.read!("data/07.txt")
|> String.split(["\n", "\r\n"])
|> Enum.reduce([], fn line, insts ->
  case Regex.run(input_regex, line) do
    [_, loc, _, "at", x, y] ->
      xi = String.to_integer(x)
      yi = String.to_integer(y)

      [{loc, {:abs, xi, yi}} | insts]

    [_, loc, _, _, _, _, dx, dy, "from", rel] ->
      dxi = String.to_integer(dx)
      dyi = String.to_integer(dy)

      [{loc, {:rel, dxi, dyi, rel}} | insts]

    [_, loc, _, _, _, _, _, _, _, _, "between", a, b] ->
      [{loc, {:between, a, b}} | insts]

    _ ->
      insts
  end
end)
|> Enum.reduce(%{}, fn {point, inst}, point_map ->
  {point_map, px, py} = get_var.(point_map, point)

  case inst do
    {:abs, x, y} ->
      Zee3.program solver do
        assert px == x
        assert py == y
      end

      point_map

    {:rel, dx, dy, rel} ->
      {point_map, rx, ry} = get_var.(point_map, rel)

      Zee3.program solver do
        assert rx + dx == px
        assert ry + dy == py
      end

      point_map

    {:between, a, b} ->
      {point_map, ax, ay} = get_var.(point_map, a)
      {point_map, bx, by} = get_var.(point_map, b)

      Zee3.program solver do
        assert px - ax == bx - px
        assert py - ay == by - py
      end

      point_map
  end
end)

# Fails because Zee3 doesn't implement deserializing Reals
# {:sat, model} = Zee3.check_sat_and_get_model!(solver)

{:ok, [_, %Zee3.Smt2.List{value: model}]} =
  Zee3.eval_smt2_code(
    solver,
    """
    (check-sat)
    (get-model)
    """
  )

vals =
  model
  |> Enum.reduce(%{}, fn %Zee3.Smt2.List{
                           value: [_, %Zee3.Smt2.Symbol{value: var_name}, _, _, value]
                         },
                         acc ->
    case value do
      %Zee3.Smt2.Symbol{value: v} ->
        Map.put(acc, var_name, String.to_integer(String.slice(v, 0..-3//1)))

      %Zee3.Smt2.List{
        value: [%Zee3.Smt2.Symbol{value: "-"}, %Zee3.Smt2.Symbol{value: v}]
      } ->
        Map.put(acc, var_name, -String.to_integer(String.slice(v, 0..-3//1)))

      _ ->
        # Curse you, Eric Wastl
        acc
    end
  end)

Zee3.stop_solver(solver)

IO.puts("Part 1: #{vals["SHOVEL_x"]},#{vals["SHOVEL_y"]}")
IO.puts("Part 2: #{vals["X_x"]},#{vals["X_y"]}")
