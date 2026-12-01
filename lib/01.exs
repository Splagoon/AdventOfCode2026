ids =
  File.read!("data/01.txt")
  |> String.split(["\n", "\r\n"])
  |> Enum.filter(&(&1 != ""))
  |> Enum.map(&String.to_integer/1)

sorted =
  ids
  |> Enum.frequencies()
  |> then(fn m ->
    Map.keys(m) |> Enum.sort(&(Map.fetch(m, &1) >= Map.fetch(m, &2)))
  end)

part1 =
  sorted
  |> Enum.take(3)
  |> Enum.reduce(&Kernel.*/2)

part2 =
  sorted
  |> Enum.reverse()
  |> Enum.take(3)
  |> Enum.reduce(&Kernel.*/2)

IO.puts("Part 1: #{part1}")
IO.puts("Part 2: #{part2}")
