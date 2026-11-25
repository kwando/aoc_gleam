import aoc/vec2.{type Vec2}
import gleam/dict
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import iv

pub fn pt_1(input: String) {
  let tiles = parse(input)

  tiles
  |> list.combination_pairs
  |> list.map(area)
  |> list.max(int.compare)
  |> result.unwrap(-1)
}

fn parse(input: String) -> List(#(Int, Int)) {
  input
  |> string.trim
  |> string.split("\n")
  |> list.map(fn(line) {
    let assert Ok([x, y]) = line |> string.split(",") |> list.try_map(int.parse)
    #(x, y)
  })
}

fn area(corners: #(Vec2, Vec2)) {
  { int.absolute_value(corners.0.0 - corners.1.0) + 1 }
  * { int.absolute_value(corners.0.1 - corners.1.1) + 1 }
}

type Span {
  Span(left: Int, right: Int)
}

pub fn pt_2(input: String) {
  let tiles = parse(input)
  let assert [first, ..] = tiles
  let edges = tiles |> list.append([first]) |> list.window_by_2

  let ys = tiles |> list.map(fn(tile) { tile.1 }) |> compressed_rows
  let y_indices =
    ys
    |> list.index_map(fn(y, index) { #(y, index) })
    |> dict.from_list
  let rows =
    ys |> list.map(fn(y) { allowed_intervals(y, edges) }) |> iv.from_list

  let indexed_tiles =
    list.map(tiles, fn(tile) {
      let assert Ok(y) = dict.get(y_indices, tile.1)
      #(tile, y)
    })

  indexed_tiles
  |> list.combination_pairs
  |> list.fold(0, fn(best, pair) {
    let #(#(a, ay), #(b, by)) = pair
    let candidate = area(#(a, b))
    let columns = Span(left: int.min(a.0, b.0), right: int.max(a.0, b.0))
    let top = int.min(ay, by)
    let row_count = int.absolute_value(ay - by) + 1
    case candidate > best && rows_cover(rows, top, row_count, columns) {
      True -> candidate
      False -> best
    }
  })
}

fn compressed_rows(coordinates: List(Int)) -> List(Int) {
  coordinates
  |> list.unique
  |> list.sort(int.compare)
  |> list.fold_right([], fn(rows, y) {
    // The allowed spans stay the same throughout each gap.
    case rows {
      [next, ..] if next - y > 1 -> [y, y + 1, ..rows]
      _ -> [y, ..rows]
    }
  })
}

fn allowed_intervals(y: Int, edges: List(#(Vec2, Vec2))) -> List(Span) {
  let #(crossings, boundary) =
    list.fold(edges, #([], []), fn(acc, edge) {
      let #(crossings, boundary) = acc
      let #(#(x1, y1), #(x2, y2)) = edge
      let low = int.min(y1, y2)
      let high = int.max(y1, y2)
      case y1 == y2 {
        True if y == y1 -> #(crossings, [
          Span(left: int.min(x1, x2), right: int.max(x1, x2)),
          ..boundary
        ])
        False if low <= y && y < high -> #([x1, ..crossings], boundary)
        // The half-open crossing rule excludes the high endpoint, but it
        // is still an allowed boundary tile.
        False if y == high -> #(crossings, [Span(x1, x1), ..boundary])
        _ -> acc
      }
    })

  let interior =
    crossings
    |> list.sort(int.compare)
    |> list.sized_chunk(2)
    |> list.map(fn(pair) {
      let assert [left, right] = pair
      Span(left, right)
    })

  list.append(interior, boundary)
  |> list.sort(fn(a, b) { int.compare(a.left, b.left) })
  |> list.fold([], merge_span)
  |> list.reverse
}

fn merge_span(merged: List(Span), next: Span) -> List(Span) {
  case merged {
    // Adjacent spans also merge: there is no integer tile between them.
    [Span(left, right), ..rest] if next.left <= right + 1 -> [
      Span(left, int.max(right, next.right)),
      ..rest
    ]
    _ -> [next, ..merged]
  }
}

fn rows_cover(rows: iv.Array(List(Span)), top: Int, count: Int, columns: Span) {
  let assert Ok(candidate_rows) = iv.slice(rows, start: top, size: count)
  iv.all(candidate_rows, fn(spans) {
    list.any(spans, fn(span) {
      span.left <= columns.left && columns.right <= span.right
    })
  })
}
