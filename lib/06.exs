input_regex = ~r/^(\d+)-([\d,]+)$/

input =
  File.read!("data/06.txt")
  |> String.split(["\n", "\r\n"])
  |> Enum.reduce([], fn line, acc ->
    case Regex.run(input_regex, line) do
      [_, w, cs] ->
        [{String.to_integer(w), String.split(cs, ",") |> Enum.map(&String.to_integer/1)} | acc]

      _ ->
        acc
    end
  end)

build_connections = fn f, instructions, connections ->
  case instructions do
    [] ->
      connections

    [{w, cs} | remaining] ->
      new_connections =
        for c <- cs, reduce: Map.update(connections, w, cs, fn existing -> existing ++ cs end) do
          acc ->
            Map.update(acc, c, [w], fn existing -> [w | existing] end)
        end

      f.(f, remaining, new_connections)
  end
end

connections = build_connections.(build_connections, input, Map.new())

corners =
  connections
  |> Map.to_list()
  |> Enum.filter(fn {_, cs} -> length(cs) == 2 end)
  |> Enum.map(&elem(&1, 0))
  |> Enum.take(3)

shortest_distance = fn start, target, bound ->
  loop = fn f, frontier, visited ->
    case frontier do
      [] ->
        -1

      [{^target, dist} | _] ->
        dist

      [{wire, dist} | remaining] ->
        edges = Map.get(connections, wire)

        {new_frontier, new_visited} =
          for edge <- edges, reduce: {remaining, visited} do
            acc = {r, v} ->
              cond do
                MapSet.member?(v, edge) ->
                  acc

                dist + 1 > bound ->
                  acc

                true ->
                  {r ++ [{edge, dist + 1}], MapSet.put(v, edge)}
              end
          end

        f.(f, new_frontier, new_visited)
    end
  end

  loop.(loop, [{start, 0}], MapSet.new([start]))
end

grid_size =
  floor(:math.sqrt(map_size(connections)))

known_coords = [{1, 47, 30}, {2, 29, 59}, {3, 56, 35}]

coords_at_distance = fn x, y, r ->
  for cx <- (x - r)..(x + r), cy <- (y - r)..(y + r), reduce: [] do
    acc ->
      if abs(x - cx) + abs(y - cy) == r do
        [{cx, cy} | acc]
      else
        acc
      end
  end
end

part1 =
  for corner <- corners, reduce: Map.keys(connections) do
    candidates ->
      Enum.filter(candidates, &(shortest_distance.(&1, corner, grid_size - 1) == grid_size - 1))
  end
  |> List.first()

IO.puts("Part 1: #{part1}")

{part2_x, part2_y} =
  known_coords
  |> Enum.map(fn {w, x, y} ->
    r = shortest_distance.(w, 2026, grid_size * grid_size)
    MapSet.new(coords_at_distance.(x, y, r))
  end)
  |> Enum.reduce(&MapSet.intersection/2)
  |> MapSet.to_list()
  |> List.first()

IO.puts("Part 2: #{part2_x},#{part2_y}")
