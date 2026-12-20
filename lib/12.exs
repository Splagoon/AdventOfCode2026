parse_grid = fn text ->
  text
  |> String.split(["\n", "\r\n"])
  |> Enum.with_index()
  |> Enum.reduce(%{}, fn {row, row_index}, acc ->
    row
    |> String.graphemes()
    |> Enum.with_index()
    |> Enum.reduce(acc, fn {col, col_index}, acc ->
      Map.put(acc, {col_index, row_index}, col)
    end)
  end)
end

manhattan_distance = fn {x1, y1}, {x2, y2} ->
  abs(x1 - x2) + abs(y1 - y2)
end

a_star_mundane = fn start, goal, room_layout ->
  loop = fn f, open_set, g_score ->
    case PriorityQueue.pop(open_set, nil) do
      {nil, _} ->
        nil

      {{_, ^goal}, _} ->
        Map.get(g_score, goal)

      {{_, pos = {x, y}}, rest} ->
        {new_open_set, new_g_score} =
          for next_pos <- [{x, y - 1}, {x + 1, y}, {x, y + 1}, {x - 1, y}],
              reduce: {rest, g_score} do
            {open_set, g_score} ->
              case Map.get(room_layout, pos, "#") do
                "#" ->
                  {open_set, g_score}

                "." ->
                  tentative_g_score = Map.get(g_score, pos) + 1

                  if tentative_g_score < Map.get(g_score, next_pos, 999_999_999) do
                    f_score = tentative_g_score + manhattan_distance.(next_pos, goal)

                    {PriorityQueue.put(open_set, f_score, next_pos),
                     Map.put(g_score, next_pos, tentative_g_score)}
                  else
                    {open_set, g_score}
                  end
              end
          end

        f.(f, new_open_set, new_g_score)
    end
  end

  open_set = PriorityQueue.new() |> PriorityQueue.put(0, start)
  loop.(loop, open_set, %{start => 0})
end

input =
  File.read!("data/12.txt")
  |> String.split(["\n\n\n", "\r\n\r\n\r\n"])
  |> Enum.reduce(%{}, fn room, acc ->
    [name_input | layouts] =
      String.split(room, ["\n\n", "\r\n\r\n"])

    [recursive_layout, mundane_layout] = Enum.map(layouts, parse_grid)

    {max_x, max_y} =
      mundane_layout
      |> Map.keys()
      |> Enum.max_by(fn {x, y} -> x * y end)

    borders =
      mundane_layout
      |> Enum.reduce([], fn {pos = {x, y}, tile}, acc ->
        if tile == "." and (x == 0 or y == 0 or x == max_x or y == max_y),
          do: [pos | acc],
          else: acc
      end)

    paths =
      for start <- borders, goal <- borders, start != goal, reduce: [] do
        acc ->
          case a_star_mundane.(start, goal, mundane_layout) do
            nil -> acc
            path_length -> [{start, goal, path_length} | acc]
          end
      end

    "Room \"" <> <<room_name::utf8>> <> "\":" = name_input

    Map.put(acc, to_string([room_name]), {recursive_layout, paths})
  end)

{room_max_x, room_max_y} =
  Map.get(input, "T")
  |> elem(0)
  |> Map.keys()
  |> Enum.max_by(fn {x, y} -> x * y end)

build_recursive_paths = fn paths_map, recursive_layout, level ->
  room_width = (room_max_x + 1) ** level
  room_height = (room_max_y + 1) ** level

  search_max_x = room_width * (room_max_x + 1) - 1
  search_max_y = room_height * (room_max_y + 1) - 1

  all_paths =
    for {{x, y}, room_name} <- recursive_layout,
        {{start_x, start_y}, {end_x, end_y}, path_length} <-
          Map.get(paths_map, {room_name, level - 1}, []),
        reduce: %{} do
      acc ->
        offset_x = room_width * x
        offset_y = room_height * y

        new_start = {start_x + offset_x, start_y + offset_y}
        new_path = {new_start, {end_x + offset_x, end_y + offset_y}, path_length}

        Map.update(acc, new_start, [new_path], &[new_path | &1])
    end

  loop = fn f, search_space, acc ->
    case search_space do
      [] ->
        acc

      [path = {start, {end_x, end_y}, path_length} | rest] ->
        if path_length > 0 and
             (end_x == 0 or end_y == 0 or end_x == search_max_x or end_y == search_max_y) do
          f.(f, rest, [path | acc])
        else
          next_paths =
            [{end_x, end_y - 1}, {end_x + 1, end_y}, {end_x, end_y + 1}, {end_x - 1, end_y}]
            |> Enum.flat_map(fn new_start ->
              Map.get(all_paths, new_start, [])
              |> Enum.map(fn {_, new_end, added_length} ->
                {start, new_end, path_length + added_length + 1}
              end)
            end)

          f.(f, next_paths ++ rest, acc)
        end
    end
  end

  search_start =
    all_paths
    |> Enum.reduce([], fn {{x, y}, paths}, acc ->
      if x == 0 or y == 0 or x == search_max_x or y == search_max_y,
        do: paths ++ acc,
        else: acc
    end)

  loop.(loop, search_start, [])
end

max_level = 9

paths_map =
  input
  |> Enum.reduce(%{}, fn {room_name, {_, mundane_paths}}, acc ->
    Map.put(acc, {room_name, 0}, mundane_paths)
  end)
  |> then(fn map ->
    for level <- 1..max_level, {room_name, {recursive_layout, _}} <- input, reduce: map do
      acc ->
        Map.put(acc, {room_name, level}, build_recursive_paths.(acc, recursive_layout, level))
    end
  end)

part1 =
  Map.get(paths_map, {"T", max_level})
  |> Enum.reduce(-1, fn {{start_x, _}, {end_x, _}, path_length}, best_found ->
    if start_x == 0 and end_x == (room_max_x + 1) ** (max_level + 1) - 1 and
         (best_found < 0 or path_length < best_found),
       do: path_length,
       else: best_found
  end)

IO.puts("Part 1: #{part1}")
