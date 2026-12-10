input_regex = ~r/Seed: (\w+)\r?\nPassword start: (\d+)\r?\nPassword length: (\d+)/

{seed, password_start, password_length} =
  File.read!("data/08.txt")
  |> then(&Regex.run(input_regex, &1))
  |> then(fn [_, seed, start, length] ->
    {seed, String.to_integer(start), String.to_integer(length)}
  end)

seed_length = String.length(seed)

step_lookup =
  1..15_000_000
  |> Enum.reduce({[{0, 0}], 0}, fn step, {steps, prev_end} ->
    new_end = prev_end + step + 1
    {[{step, prev_end + 1} | steps], new_end}
  end)
  |> then(fn {lookup, _} -> lookup |> Enum.reverse() |> :array.from_list() end)

get_step_at = fn pos ->
  loop = fn f, search_begin, search_end ->
    mid = search_begin + div(search_end - search_begin, 2)
    ret = {step, step_start} = :array.get(mid, step_lookup)

    cond do
      pos < step_start ->
        f.(f, search_begin, mid - 1)

      pos > step_start + step ->
        f.(f, mid + 1, search_end)

      true ->
        ret
    end
  end

  loop.(loop, 0, :array.size(step_lookup))
end

get_char_at = fn f, pos ->
  if pos < seed_length do
    String.at(seed, pos)
  else
    {step, step_start} = get_step_at.(pos - seed_length)
    ref_pos = step * 2 - (pos - step_start - seed_length)
    f.(f, ref_pos)
  end
end

get_password = fn start ->
  for i <- (start - 1)..(start + password_length - 2) do
    get_char_at.(get_char_at, i)
  end
end

IO.puts("Part 1: #{get_password.(password_start)}")
IO.puts("Part 2: #{get_password.(password_start + 100_000_000_000_000)}")
