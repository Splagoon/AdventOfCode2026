input =
  File.read!("data/03.txt")
  |> String.split(["\n", "\r\n"])
  |> Enum.with_index()
  |> Enum.flat_map(fn {row, row_index} ->
    row
    |> String.graphemes()
    |> Enum.with_index()
    |> Enum.reduce([], fn {col, col_index}, acc ->
      case col do
        "#" -> [{col_index, row_index} | acc]
        _ -> acc
      end
    end)
  end)

input_set = MapSet.new(input)

max_square_size = 142

find_squares = fn x, y, i, allow_rotations ->
  for o <- 0..if(allow_rotations, do: i - 1, else: 0), reduce: 0 do
    acc ->
      if MapSet.member?(input_set, {x + i - o, y + o}) and
           MapSet.member?(input_set, {x - o, y + i - o}) and
           MapSet.member?(input_set, {x + i - o * 2, y + i}) do
        acc + 1
      else
        acc
      end
  end
end

count_squares = fn f, trees, allow_rotations, found ->
  case trees do
    [] ->
      found

    [{x, y} | remaining] ->
      new_found =
        for i <- 1..max_square_size, reduce: 0 do
          acc ->
            acc + find_squares.(x, y, i, allow_rotations)
        end

      f.(f, remaining, allow_rotations, found + new_found)
  end
end

part1 = count_squares.(count_squares, input, false, 0)
part2 = count_squares.(count_squares, input, true, 0)

IO.puts("Part 1: #{part1}")
IO.puts("Part 2: #{part2}")
