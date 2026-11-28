import gleam/dict
import gleam/list
import gleam/result
import gleam/string

pub type ParseResult =
  dict.Dict(String, List(String))

pub fn parse(input: String) -> ParseResult {
  input
  |> string.trim
  |> string.replace(":", "")
  |> string.split("\n")
  |> list.map(fn(entries) {
    let assert [key, ..outs] = string.split(entries, " ")
    #(key, outs)
  })
  |> dict.from_list
}

pub fn pt_1(input: ParseResult) {
  count_paths(input, "you", "out", 0)
}

fn count_paths(graph, node, target, paths) {
  case node == target {
    True -> paths + 1
    False -> {
      case dict.get(graph, node) {
        Ok(outputs) ->
          list.fold(outputs, paths, fn(paths, child) {
            count_paths(graph, child, target, paths)
          })
        Error(_) -> paths
      }
    }
  }
}

pub fn pt_2(input: ParseResult) {
  let #(paths, _) = count_paths_fft_dac(input, "svr", False, False, dict.new())
  paths
}

fn count_paths_fft_dac(graph, node, seen_fft, seen_dac, cache) {
  let seen_fft = seen_fft || node == "fft"
  let seen_dac = seen_dac || node == "dac"
  let key = #(node, seen_fft, seen_dac)

  case dict.get(cache, key) {
    Ok(paths) -> #(paths, cache)
    Error(Nil) -> {
      let #(paths, cache) = case node, seen_fft, seen_dac {
        "out", True, True -> #(1, cache)
        "out", _, _ -> #(0, cache)
        _, _, _ -> {
          let outputs = dict.get(graph, node) |> result.unwrap([])
          list.fold(outputs, #(0, cache), fn(acc, child) {
            let #(paths, cache) = acc
            let #(child_paths, cache) =
              count_paths_fft_dac(graph, child, seen_fft, seen_dac, cache)
            #(paths + child_paths, cache)
          })
        }
      }
      #(paths, dict.insert(cache, key, paths))
    }
  }
}
