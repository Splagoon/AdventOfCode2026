input_regex = ~r/\[(\d->\d|[*\/]\d|\d|oct|bksp)\]/

input =
  File.read!("data/05.txt")
  |> then(&Regex.scan(input_regex, &1))
  |> Enum.map(&List.last/1)
  |> Enum.map(
    &case &1 do
      "*" <> <<a::utf8>> ->
        {:mul, String.to_integer(<<a::utf8>>)}

      "/" <> <<a::utf8>> ->
        {:div, String.to_integer(<<a::utf8>>)}

      <<a::utf8>> <> "->" <> <<b::utf8>> ->
        {:rep, String.to_integer(<<a::utf8>>), String.to_integer(<<b::utf8>>)}

      "oct" ->
        :oct

      "bksp" ->
        :bksp

      a ->
        {:num, String.to_integer(a)}
    end
  )

press_button = fn button, display ->
  new_display =
    case button do
      {:num, a} ->
        display * 10 + a

      {:mul, a} ->
        display * a

      {:div, a} ->
        div(display, a)

      {:rep, a, b} ->
        display
        |> Integer.to_string()
        |> String.replace(Integer.to_string(a), Integer.to_string(b))
        |> String.to_integer()

      :oct ->
        display
        |> Integer.to_string(8)
        |> String.to_integer()

      :bksp ->
        div(display, 10)
    end

  if new_display > 9999, do: display, else: new_display
end

find_numbers = fn f, found ->
  new_found =
    for n <- found, button <- input, into: found do
      press_button.(button, n)
    end

  # Nothing new found
  if MapSet.size(new_found) == MapSet.size(found) do
    found
  else
    f.(f, new_found)
  end
end

part1 =
  for a <- input, b <- input, c <- input, into: MapSet.new() do
    [a, b, c]
    |> Enum.reduce(0, press_button)
  end
  |> Enum.sum()

IO.puts("Part 1: #{part1}")

part2 =
  find_numbers.(find_numbers, MapSet.new([0]))
  |> Enum.sum()

IO.puts("Part 2: #{part2}")
