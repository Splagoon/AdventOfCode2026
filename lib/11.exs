input_regex = ~r/^acc = (?:acc (\+) (-?\d+)|(-?\d+) (-) acc)(?: if acc ([<>]) (-?\d+))?($)/

input =
  File.read!("data/11.txt")
  |> String.split(["\n", "\r\n"])
  |> Enum.reduce([], fn line, insts ->
    parse_condition = fn condition ->
      case condition do
        ["", "", ""] -> nil
        [">", rhs, ""] -> {:gt, String.to_integer(rhs)}
        ["<", rhs, ""] -> {:lt, String.to_integer(rhs)}
      end
    end

    case Regex.run(input_regex, line) do
      [_, "+", rhs, "", "" | condition] ->
        [{{:add, String.to_integer(rhs)}, parse_condition.(condition)} | insts]

      [_, "", "", lhs, "-" | condition] ->
        [{{:sub, String.to_integer(lhs)}, parse_condition.(condition)} | insts]

      nil ->
        insts
    end
  end)

condition_met? = fn acc, condition ->
  case condition do
    nil -> true
    {:lt, n} -> acc < n
    {:gt, n} -> acc > n
  end
end

run_program = fn acc, insts ->
  for {inst, condition} <- Enum.reverse(insts), reduce: acc do
    acc ->
      if condition_met?.(acc, condition) do
        case inst do
          {:add, n} -> acc + n
          {:sub, n} -> n - acc
        end
      else
        acc
      end
  end
end

IO.puts("Part 1: #{run_program.(2026, input)}")

try_merge = fn {lo1, hi1}, {lo2, hi2} ->
  cond do
    lo1 == lo2 and hi1 == hi2 ->
      {lo1, lo2}

    hi1 == lo2 or hi1 == lo2 - 1 ->
      # lo1 < hi1 < lo2 < hi2
      {lo1, hi2}

    hi2 == lo1 or hi2 == lo1 - 1 ->
      # lo2 < hi2 < lo1 < hi1
      {lo2, hi1}

    lo1 <= lo2 and lo2 <= hi2 and hi2 <= hi1 ->
      # lo1 < lo2 < hi2 < hi1
      {lo1, hi1}

    lo2 <= lo1 and lo1 <= hi1 and hi1 <= hi2 ->
      # lo2 < lo1 < hi1 < hi2
      {lo2, hi2}

    lo1 <= lo2 and lo2 + 1 <= hi1 and hi1 <= hi2 ->
      # lo1 < lo2 < hi1 < hi2
      {lo1, hi2}

    lo2 <= lo1 and lo1 + 1 <= hi2 and hi2 <= hi1 ->
      # lo2 < lo1 < hi2 < hi1
      {lo2, hi1}

    true ->
      nil
  end
end

merge_ranges = fn f, all_ranges ->
  all_ranges = Enum.with_index(all_ranges)

  loop_inner = fn l, r1, i1, ranges, skipped ->
    case ranges do
      [] ->
        nil

      [{^r1, ^i1} | rest] ->
        l.(l, r1, i1, rest, skipped)

      [{r2, i2} | rest] ->
        case try_merge.(r1, r2) do
          nil ->
            l.(l, r1, i1, rest, [r2 | skipped])

          merged ->
            for {r, i} <- rest, reduce: [merged | skipped] do
              acc ->
                if i == i1 or i == i2, do: acc, else: [r | acc]
            end
        end
    end
  end

  loop_outer = fn l, ranges, skipped ->
    case ranges do
      [] ->
        skipped

      [{r1, i1} | rest] ->
        case loop_inner.(loop_inner, r1, i1, all_ranges, []) do
          nil -> l.(l, rest, [r1 | skipped])
          merged -> f.(f, merged)
        end
    end
  end

  loop_outer.(loop_outer, all_ranges, [])
end

undo_instruction = fn acc, inst ->
  case inst do
    {:add, n} ->
      acc - n

    {:sub, n} ->
      -(acc - n)
  end
end

range_valid? = fn {lo, hi} -> lo <= hi end

part2 =
  for {inst, condition} <- input, reduce: {[{2026, 2026}], 1} do
    {ranges, i} ->
      IO.puts("Ranges: #{length(ranges)}; i=#{i}")

      new_ranges =
        for {lo, hi} <- ranges, reduce: [] do
          ranges ->
            [new_lo, new_hi] =
              [lo, hi]
              |> Enum.map(&undo_instruction.(&1, inst))
              |> Enum.sort()

            case condition do
              nil ->
                [{new_lo, new_hi} | ranges]

              {:lt, n} ->
                [{max(n, lo), hi}, {new_lo, min(n - 1, new_hi)}]
                |> Enum.filter(range_valid?)
                |> then(&(&1 ++ ranges))

              {:gt, n} ->
                [{lo, min(n, hi)}, {max(n + 1, new_lo), new_hi}]
                |> Enum.filter(range_valid?)
                |> then(&(&1 ++ ranges))
            end
        end
        |> then(&merge_ranges.(merge_ranges, &1))

      {new_ranges, i + 1}
  end
  |> elem(0)

count_ranges = fn ranges ->
  for {lo, hi} <- ranges, reduce: 0 do
    acc -> acc + (hi - lo) + 1
  end
end

IO.puts("Part 2: #{count_ranges.(part2)}")
