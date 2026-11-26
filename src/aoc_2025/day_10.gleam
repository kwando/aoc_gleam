import gleam/int
import gleam/list
import gleam/string

pub fn pt_1(input: String) {
  input
  |> string.trim_end
  |> string.split("\n")
  |> list.map(parse_line)
  |> list.fold(0, fn(sum, problem) {
    let #(lights, switches) = problem

    sum + minimum_switches(lights, switches)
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

  let assert Ok(lights) =
    lights
    |> string.slice(1, string.length(lights) - 2)
    |> string.replace(".", "0")
    |> string.replace("#", "1")
    |> string.reverse
    |> int.base_parse(2)

  let buttons =
    list.reverse(rest)
    |> list.drop(1)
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

  #(lights, buttons)
}

pub fn pt_2(input: String) {
  todo
}
