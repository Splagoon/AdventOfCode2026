input =
  File.read!("data/10.txt")
  |> String.split(["\n\n", "\r\n\r\n"])
  |> Enum.map(fn region ->
    region
    |> String.split(["\n", "\r\n"])
    |> Enum.with_index()
    |> Enum.reduce({[], [], MapSet.new()}, fn {row, row_index}, {robots, shelters, walls} ->
      row
      |> String.graphemes()
      |> Enum.with_index()
      |> Enum.reduce({robots, shelters, walls}, fn {col, col_index},
                                                   acc = {robots, shelters, walls} ->
        pos = {col_index, row_index}

        case col do
          "." -> acc
          "#" -> {robots, shelters, MapSet.put(walls, pos)}
          "@" -> {[pos | robots], shelters, walls}
          "S" -> {robots, [pos | shelters], walls}
        end
      end)
    end)
  end)

try_move = fn pos = {x, y}, dir, walls ->
  next_pos =
    case dir do
      :n -> {x, y - 1}
      :e -> {x + 1, y}
      :s -> {x, y + 1}
      :w -> {x - 1, y}
    end

  if MapSet.member?(walls, next_pos),
    do: pos,
    else: next_pos
end

distance = fn robots, shelters ->
  # The lower bound of instructions for `robots` to reach `shelters`
  # is largest Manhattan distance of each robot
  for {{rx, ry}, {sx, sy}} <- Enum.zip(robots, shelters), reduce: 0 do
    acc ->
      d = abs(rx - sx) + abs(ry - sy)
      if d > acc, do: d, else: acc
  end
end

a_star = fn start, goal, walls ->
  loop = fn f, open_set, g_score ->
    case PriorityQueue.pop(open_set, nil) do
      {nil, _} ->
        Map.get(g_score, goal)

      {{_, ^goal}, _} ->
        Map.get(g_score, goal)

      {{_, robots}, rest} ->
        # if robots == goal, do: IO.puts("May have reached goal with g=#{Map.get(g_score, robots)}")

        {new_open_set, new_g_score} =
          for dir <- [:n, :e, :s, :w], reduce: {rest, g_score} do
            {open_set, g_score} ->
              new_robots = Enum.map(robots, &try_move.(&1, dir, walls))

              if new_robots == robots do
                # No movement
                {open_set, g_score}
              else
                tentative_g_score = Map.get(g_score, robots) + 1

                if tentative_g_score < Map.get(g_score, new_robots, 9_999_999) do
                  f_score = tentative_g_score + distance.(new_robots, goal)

                  {PriorityQueue.put(open_set, f_score, new_robots),
                   Map.put(g_score, new_robots, tentative_g_score)}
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

part1 =
  input
  |> Enum.reduce(1, fn {robots, shelters, walls}, acc ->
    acc *
      (Enum.zip(robots, shelters)
       |> Enum.reduce(0, fn {robot, shelter}, acc ->
         acc + a_star.([robot], [shelter], walls)
       end))
  end)

IO.puts("Part 1: #{part1}")

part2 =
  input
  |> Enum.map(fn {robots, shelters, walls} -> a_star.(robots, shelters, walls) end)
  |> Enum.reduce(&Kernel.*/2)

IO.puts("Part 2: #{part2}")
