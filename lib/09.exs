input =
  File.read!("data/09.txt")
  |> String.split(["\n", "\r\n"])
  |> Enum.with_index()
  |> Enum.flat_map(fn {row, row_index} ->
    row
    |> String.graphemes()
    |> Enum.with_index()
    |> Enum.map(fn {col, col_index} ->
      values =
        case col do
          "." -> {[], [:n, :e, :s, :w]}
          "#" -> {[], []}
          "-" -> {[], [:e, :w]}
          "|" -> {[], [:n, :s]}
          "F" -> {[], [:e, :s]}
          "7" -> {[], [:w, :s]}
          "L" -> {[], [:e, :n]}
          "J" -> {[], [:w, :n]}
        end

      {{col_index, row_index}, values}
    end)
  end)
  |> Map.new()

circuit_length =
  input
  |> Map.values()
  |> Enum.count(fn {_, ts} ->
    length(ts) > 0
  end)

dirs_to_trace = fn dirs ->
  case dirs do
    {[:e, :w], _} -> "-"
    {[:w, :e], _} -> "-"
    {[:n, :s], _} -> "|"
    {[:s, :n], _} -> "|"
    {[:e, :s], _} -> "F"
    {[:s, :e], _} -> "F"
    {[:w, :s], _} -> "7"
    {[:s, :w], _} -> "7"
    {[:e, :n], _} -> "L"
    {[:n, :e], _} -> "L"
    {[:w, :n], _} -> "J"
    {[:n, :w], _} -> "J"
    {[], []} -> "#"
    _ -> "."
  end
end

print_grid = fn grid ->
  {max_x, max_y} =
    grid
    |> Map.keys()
    |> Enum.max_by(fn {x, y} -> x * y end)

  for y <- 0..max_y do
    line =
      for x <- 0..max_x, reduce: "" do
        acc ->
          c =
            Map.get(grid, {x, y})
            |> dirs_to_trace.()

          acc <> c
      end

    IO.puts(line)
  end

  grid
end

opposite = fn d ->
  case d do
    :n -> :s
    :e -> :w
    :s -> :n
    :w -> :e
  end
end

move = fn {x, y}, dir ->
  case dir do
    :n -> {x, y - 1}
    :e -> {x + 1, y}
    :s -> {x, y + 1}
    :w -> {x - 1, y}
  end
end

get_neighbors = fn grid, p ->
  [:n, :e, :s, :w]
  |> Enum.reduce(%{}, fn d, acc ->
    Map.put(acc, d, Map.get(grid, move.(p, d), {[], []}))
  end)
end

pin = fn f, grid, p, pin ->
  for {d, {n_pins, n_ts}} <- get_neighbors.(grid, p), reduce: Map.put(grid, p, {pin, pin}) do
    grid ->
      np = move.(p, d)
      od = opposite.(d)

      cond do
        d in pin and od not in n_pins ->
          new_n_pins = [od | n_pins]

          if length(new_n_pins) == 2 do
            f.(f, grid, np, new_n_pins)
          else
            Map.put(
              grid,
              np,
              {new_n_pins, n_ts}
            )
          end

        d not in pin and od in n_ts ->
          new_n_ts = n_ts -- [od]

          if length(new_n_ts) == 2,
            do: f.(f, grid, np, new_n_ts),
            else: Map.put(grid, np, {n_pins, new_n_ts})

        true ->
          grid
      end
  end
end

circuit_valid? = fn grid, start_point ->
  loop = fn f, from, point, visited ->
    if MapSet.member?(visited, point) do
      grid
      |> Map.keys()
      |> Enum.all?(&(MapSet.member?(visited, &1) or Map.get(grid, &1) == {[], []}))
    else
      case Map.get(grid, point, []) do
        {_, []} ->
          IO.puts("that's a wall")
          false

        {[t1, t2], _} ->
          neighbors = get_neighbors.(grid, point)

          {n1, _} = Map.get(neighbors, t1)
          {n2, _} = Map.get(neighbors, t2)

          c1 = opposite.(t1) in n1
          c2 = opposite.(t2) in n2

          if c1 and c2 do
            of = opposite.(from)
            next_dir = if of == t1, do: t2, else: t1
            f.(f, next_dir, move.(point, next_dir), MapSet.put(visited, point))
          else
            false
          end

        {_, _} ->
          :maybe
      end
    end
  end

  case Map.get(grid, start_point) do
    {[d1, d2], _} ->
      c1 = loop.(loop, d1, start_point, MapSet.new())
      c2 = loop.(loop, d2, start_point, MapSet.new())

      case {c1, c2} do
        {true, true} -> true
        {false, _} -> false
        {_, false} -> false
        _ -> :maybe
      end

    _ ->
      :maybe
  end
end

can_pin? = fn grid, p, pin ->
  for {d, {n_pins, n_ts}} <- get_neighbors.(grid, p), reduce: true do
    true ->
      cond do
        opposite.(d) in n_pins and d not in pin -> false
        d in pin and opposite.(d) not in n_ts -> false
        true -> true
      end

    false ->
      false
  end
end

get_possible_tiles = fn ts ->
  for t1 <- ts, t2 <- ts, reduce: MapSet.new() do
    acc ->
      cond do
        t1 == t2 -> acc
        MapSet.member?(acc, {t1, t2}) -> acc
        MapSet.member?(acc, {t2, t1}) -> acc
        true -> MapSet.put(acc, {t1, t2})
      end
  end
end

repair = fn grid, pos ->
  case Map.get(grid, pos) do
    {_, []} ->
      {grid, false}

    {[_, _], _} ->
      # Already pinned
      {grid, false}

    {_, v = [_, _]} ->
      {pin.(pin, grid, pos, v), true}

    {pins, ts} ->
      neighbors = get_neighbors.(grid, pos)

      {yes_conns, no_conns, maybe_conns} =
        for t <- ts, reduce: {[], [], []} do
          {yes, no, maybe} ->
            {_, nts} = Map.get(neighbors, t)

            cond do
              opposite.(t) not in nts -> {yes, [t | no], maybe}
              length(nts) == 2 -> {[t | yes], no, maybe}
              true -> {yes, no, [t | maybe]}
            end
        end

      case {yes_conns, no_conns, maybe_conns} do
        {[a, b], _, _} ->
          if can_pin?.(grid, pos, [a, b]),
            do: {pin.(pin, grid, pos, [a, b]), true},
            else: {grid, false}

        {_, [a, b], _} ->
          new_pin = [:n, :e, :s, :w] -- [a, b]

          if can_pin?.(grid, pos, new_pin),
            do: {pin.(pin, grid, pos, new_pin), true},
            else: {grid, false}

        _ ->
          new_ts =
            MapSet.new(yes_conns ++ maybe_conns)
            |> MapSet.difference(MapSet.new(no_conns))
            |> MapSet.to_list()

          cond do
            length(new_ts) == 2 and can_pin?.(grid, pos, new_ts) ->
              {pin.(pin, grid, pos, new_ts), true}

            length(new_ts) < length(ts) ->
              {Map.put(grid, pos, {pins, new_ts}), true}

            true ->
              {grid, false}
          end
      end

    _ ->
      {grid, false}
  end
end

find_path = fn grid, start, finish ->
  loop = fn f, pos, from, distance, seen ->
    cond do
      MapSet.member?(seen, pos) ->
        nil

      pos == finish ->
        distance

      true ->
        {pins, _} = Map.get(grid, pos)

        case pins -- [from] do
          [] -> nil
          [t | _] -> f.(f, move.(pos, t), opposite.(t), distance + 1, MapSet.put(seen, pos))
        end
    end
  end

  loop.(loop, start, nil, 0, MapSet.new())
end

fix_cycles = fn grid ->
  loop = fn f, grid, points, fixed_any ->
    case points do
      [] ->
        {grid, fixed_any}

      [pos | rest] ->
        case Map.get(grid, pos) do
          {_, []} ->
            f.(f, grid, rest, fixed_any)

          {[_, _], _} ->
            f.(f, grid, rest, fixed_any)

          {pins, ts} ->
            {grid, fixed_any} =
              for t <- ts -- pins, reduce: {grid, fixed_any} do
                {grid, fixed_any} ->
                  np = move.(pos, t)

                  case find_path.(grid, pos, np) do
                    nil ->
                      {grid, fixed_any}

                    ^circuit_length ->
                      {grid, fixed_any}

                    _ ->
                      new_grid =
                        grid
                        |> Map.update!(pos, fn {pins, ts} -> {pins, ts -- [t]} end)
                        |> Map.update!(np, fn {pins, ts} -> {pins, ts -- [opposite.(t)]} end)

                      {new_grid, true}
                  end
              end

            f.(f, grid, rest, fixed_any)
        end
    end
  end

  loop.(loop, grid, Map.keys(grid), false)
end

repair_all = fn f, grid, check_circuit ->
  {repaired_grid, any_repaired} =
    for p <- Map.keys(grid), reduce: {grid, false} do
      {grid, any_repaired} ->
        {new_grid, repaired} = repair.(grid, p)

        {new_grid, cycle_repaired} =
          if check_circuit,
            do: fix_cycles.(new_grid),
            else: {new_grid, false}

        {new_grid, repaired or cycle_repaired or any_repaired}
    end

  if any_repaired,
    do: f.(f, repaired_grid, check_circuit),
    else: repaired_grid
end

complete_circuit = fn grid ->
  loop = fn f, search_space ->
    case search_space do
      [] ->
        nil

      [{grid, []} | rest] ->
        if circuit_valid?.(grid, {0, 0}) do
          grid
        else
          f.(f, rest)
        end

      [{grid, [p | remaining_points]} | rest] ->
        case Map.get(grid, p) do
          {[], []} ->
            f.(f, [{grid, remaining_points} | rest])

          {[_, _], _} ->
            f.(f, [{grid, remaining_points} | rest])

          _ ->
            new_search_space =
              for {t1, t2} <- get_possible_tiles.([:n, :e, :s, :w]), reduce: rest do
                acc ->
                  [{Map.put(grid, p, {[t1, t2], [t1, t2]}), remaining_points} | acc]
              end

            f.(f, new_search_space)
        end
    end
  end

  loop.(loop, [{grid, Map.keys(grid)}])
end

get_print_cost = fn grid ->
  for {{x, y}, tile} <- grid, reduce: 0 do
    acc ->
      base_cost =
        case tile do
          "|" -> 2
          "-" -> 3
          "F" -> 5
          "7" -> 7
          "L" -> 11
          "J" -> 13
          _ -> 0
        end

      pos_factor = 1 + y + x * 1000

      acc + base_cost * pos_factor
  end
end

part1 =
  repair_all.(repair_all, input, false)

print_grid.(part1)

part1_traces =
  part1
  |> Enum.map(fn {k, v} -> {k, dirs_to_trace.(v)} end)
  |> Map.new()

IO.puts("Part 1: #{get_print_cost.(part1_traces)}")

part2 =
  repair_all.(repair_all, input, true)
  |> complete_circuit.()

part2_traces =
  part2
  |> Enum.map(fn {k, v} -> {k, dirs_to_trace.(v)} end)
  |> Map.new()

print_grid.(part2)

IO.puts("Part 2: #{get_print_cost.(part2_traces)}")
