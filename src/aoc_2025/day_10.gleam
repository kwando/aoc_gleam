import aoc/memo
import gleam/dict.{type Dict}
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/string

pub fn pt_1(input: String) {
  input
  |> string.trim_end
  |> string.split("\n")
  |> list.fold(0, fn(sum, line) {
    let #(lights, switches, _) = parse_line(line)
    sum + minimum_switches(parse_lights(lights), switches)
  })
}

fn minimum_switches(lights: Int, switches: List(Int)) -> Int {
  // Pressing a button twice cancels out, so only distinct presses are needed.
  let assert Ok(presses) =
    list.range(0, list.length(switches))
    |> list.find(fn(presses) {
      switches
      |> list.combinations(presses)
      |> list.any(fn(combination) {
        list.fold(combination, 0, int.bitwise_exclusive_or) == lights
      })
    })

  presses
}

fn parse_line(line: String) {
  let assert [lights, ..rest] =
    line
    |> string.trim
    |> string.split(" ")

  let assert [joltage, ..buttons] = list.reverse(rest)
  let buttons =
    buttons
    |> list.map(fn(btn) {
      let assert Ok(index) =
        btn
        |> string.replace("(", "")
        |> string.replace(")", "")
        |> string.split(",")
        |> list.try_map(int.parse)

      index
      |> list.fold(0, fn(acc, index) {
        int.bitwise_or(acc, int.bitwise_shift_left(1, index))
      })
    })

  #(lights, buttons, joltage)
}

fn parse_lights(lights: String) -> Int {
  let assert Ok(mask) =
    lights
    |> string.slice(1, string.length(lights) - 2)
    |> string.replace(".", "0")
    |> string.replace("#", "1")
    |> string.reverse
    |> int.base_parse(2)

  mask
}

pub fn pt_2(input: String) {
  use cache <- memo.create
  input
  |> string.trim_end
  |> string.split("\n")
  |> list.index_fold(0, fn(sum, line, machine) {
    let #(_, buttons, joltage) = parse_line(line)
    let assert Ok(targets) =
      joltage
      |> string.slice(1, string.length(joltage) - 2)
      |> string.split(",")
      |> list.try_map(int.parse)

    let subsets = button_subsets(buttons, list.length(targets))
    let assert Some(presses) =
      minimum_joltage_presses(targets, subsets, cache, machine)
    sum + presses
  })
}

type ButtonSubset {
  ButtonSubset(parity: Int, presses: Int, increments: List(Int))
}

fn button_subsets(
  buttons: List(Int),
  counter_count: Int,
) -> Dict(Int, List(ButtonSubset)) {
  let zeroes = list.repeat(0, counter_count)
  buttons
  |> list.fold([ButtonSubset(0, 0, zeroes)], fn(subsets, button) {
    let increments =
      zeroes
      |> list.index_map(fn(_, index) {
        int.bitwise_and(int.bitwise_shift_right(button, index), 1)
      })
    let with_button =
      list.map(subsets, fn(subset) {
        ButtonSubset(
          int.bitwise_exclusive_or(subset.parity, button),
          subset.presses + 1,
          list.map2(subset.increments, increments, fn(a, b) { a + b }),
        )
      })
    list.append(with_button, subsets)
  })
  |> list.group(fn(subset) { subset.parity })
}

fn minimum_joltage_presses(
  targets: List(Int),
  subsets: Dict(Int, List(ButtonSubset)),
  cache: memo.EtsTable(#(Int, List(Int)), Option(Int)),
  machine: Int,
) -> Option(Int) {
  case list.all(targets, fn(target) { target == 0 }) {
    True -> Some(0)
    False -> {
      use <- memo.memoize(cache, #(machine, targets))
      let parity =
        list.index_fold(targets, 0, fn(mask, target, index) {
          int.bitwise_or(mask, int.bitwise_shift_left(target % 2, index))
        })
      let candidates = case dict.get(subsets, parity) {
        Ok(candidates) -> candidates
        Error(Nil) -> []
      }

      // Press one time for each odd-count button. All other presses come in
      // pairs, so divide the remaining targets by two and solve again.
      list.fold(candidates, None, fn(best, subset) {
        let remaining =
          list.map2(targets, subset.increments, fn(target, increment) {
            target - increment
          })
        case list.any(remaining, fn(target) { target < 0 }) {
          True -> best
          False -> {
            let halved = list.map(remaining, fn(target) { target / 2 })
            case minimum_joltage_presses(halved, subsets, cache, machine) {
              None -> best
              Some(presses) -> {
                let total = subset.presses + 2 * presses
                Some(int.min(total, option.unwrap(best, total)))
              }
            }
          }
        }
      })
    }
  }
}
