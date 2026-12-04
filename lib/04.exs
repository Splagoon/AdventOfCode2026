input =
  File.read!("data/04.txt")
  |> String.split(["\n", "\r\n"])
  |> Enum.reduce([], fn line, acc ->
    case String.graphemes(line) do
      [] -> acc
      graphemes -> [graphemes | acc]
    end
  end)

match? = fn commands, barcode ->
  commands
  |> Enum.reverse()
  |> Stream.cycle()
  |> Enum.zip(barcode)
  |> Enum.all?(fn {command, color} -> command == color or color == "?" end)
end

try_length? = fn barcode, length ->
  find_constraint = fn f, tail ->
    case tail do
      ["?" | new_tail] -> f.(f, Enum.drop(new_tail, length - 1))
      [next | _] -> next
      [] -> "r"
    end
  end

  build_commands = fn f, barcode, commands ->
    if length(commands) == length do
      commands
    else
      case barcode do
        ["?" | tail] ->
          c = find_constraint.(find_constraint, barcode)
          f.(f, tail, [c | commands])

        [c | tail] ->
          f.(f, tail, [c | commands])

        [] ->
          commands
      end
    end
  end

  commands = build_commands.(build_commands, barcode, [])

  match?.(commands, barcode)
end

find_shortest = fn barcode ->
  loop = fn f, l ->
    if try_length?.(barcode, l), do: l, else: f.(f, l + 1)
  end

  loop.(loop, 1)
end

part1 =
  input
  |> Enum.map(find_shortest)
  |> Enum.sum()

IO.puts("Part 1: #{part1}")

part2 =
  input
  |> Enum.reduce(&Kernel.++/2)
  |> then(find_shortest)

IO.puts("Part 2: #{part2}")
