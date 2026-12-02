input_program =
  File.read!("data/02.txt")
  |> String.graphemes()
  |> Enum.reduce(
    [],
    &case &1 do
      "r" -> [0 | &2]
      "o" -> [1 | &2]
      "y" -> [2 | &2]
      "g" -> [3 | &2]
      "b" -> [4 | &2]
      "v" -> [5 | &2]
      _ -> &2
    end
  )
  |> Enum.reverse()

input_freqs = Enum.frequencies(input_program)

distance_to = fn c, n ->
  if n > c do
    n - c
  else
    n - c + 6
  end
end

execute_program_1 = fn f, waypoint, program, distance ->
  case program do
    [] ->
      distance

    [command | remaining] ->
      f.(f, command, remaining, distance + distance_to.(waypoint, command))
  end
end

execute_program_2 = fn f, waypoint, available_commands, distance ->
  commands_by_preference =
    for n <- 0..5, do: if(waypoint >= n, do: waypoint - n, else: waypoint - n + 6)

  find_best_command = fn l, commands ->
    case commands do
      [] ->
        {nil, 0}

      [command | remaining] ->
        remaining_usages = Map.get(available_commands, command, 0)

        if remaining_usages == 0 do
          l.(l, remaining)
        else
          {command, remaining_usages}
        end
    end
  end

  case find_best_command.(find_best_command, commands_by_preference) do
    {nil, _} ->
      distance

    {command, remaining_usages} ->
      f.(
        f,
        command,
        Map.put(available_commands, command, remaining_usages - 1),
        distance + distance_to.(waypoint, command)
      )
  end
end

part1 = execute_program_1.(execute_program_1, 0, input_program, 0)
part2 = execute_program_2.(execute_program_2, 0, input_freqs, 0)

IO.puts("Part 1: #{part1}")
IO.puts("Part 2: #{part2}")
