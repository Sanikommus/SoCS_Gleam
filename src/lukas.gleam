import argv
import gleam/erlang/process.{type Subject}
import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/otp/actor
import gleam/string

@external(erlang, "erlang", "monotonic_time")
pub fn current_time() -> Int

pub type BossState {
  BossState(
    found: List(Int),
    total_workers: Int,
    completed_workers: Int,
    start_ns: Int,
    n: Int,
    k: Int,
    main_process: Subject(MainMessage),
  )
}

pub type WorkerTask {
  RunSegment(start: Int, stop: Int, seq_len: Int, boss: Subject(BossMessage))
}

pub type BossMessage {
  Launch(
    limit: Int,
    seq_len: Int,
    segment_size: Int,
    self: Subject(BossMessage),
    main_process: Subject(MainMessage),
  )
  SegmentResult(results: List(Int))
}

pub type MainMessage {
  Completed
}

pub fn perfect_square(num: Int) -> Bool {
  case int.square_root(num) {
    Ok(root_float) -> {
      let rounded = float.round(root_float)
      rounded * rounded == num
    }
    Error(_) -> False
  }
}

pub fn sum_seq_squares(start: Int, length: Int) -> Int {
  let numbers = list.range(start, start + length - 1)
  list.fold(numbers, 0, fn(acc, x) { acc + x * x })
}

pub fn worker_handler(
  state: Nil,
  message: WorkerTask,
) -> actor.Next(Nil, WorkerTask) {
  case message {
    RunSegment(start, stop, seq_len, boss) -> {
      let results =
        list.range(start, stop)
        |> list.filter_map(fn(i) {
          let sum = sum_seq_squares(i, seq_len)
          case perfect_square(sum) {
            True -> Ok(i)
            False -> Error(Nil)
          }
        })
      actor.send(boss, SegmentResult(results))
      actor.continue(state)
    }
  }
}

pub fn boss_handler(
  state: BossState,
  message: BossMessage,
) -> actor.Next(BossState, BossMessage) {
  case message {
    Launch(limit, seq_len, segment_size, self, main_process) -> {
      let start_ns = current_time()
      io.println("Boss starting...")
      let segments = divide_segments(limit, segment_size)
      let worker_count = list.length(segments)
      spawn_workers(segments, seq_len, self)
      actor.continue(BossState(
        [],
        worker_count,
        0,
        start_ns,
        limit,
        seq_len,
        main_process,
      ))
    }
    SegmentResult(new_results) -> {
      let all_results = list.append(state.found, new_results)
      let done_count = state.completed_workers + 1
      case done_count == state.total_workers {
        True -> {
          let end_ns = current_time()
          let total_time = end_ns - state.start_ns
          io.println(
            "Collected results: ["
            <> string.join(list.map(all_results, int.to_string), ", ")
            <> "]",
          )
          io.println("REAL TIME: " <> int.to_string(total_time) <> " ns")

          let bench_start = current_time()
          let _ =
            list.fold(list.range(1, state.n), 0, fn(acc, i) {
              let _ = perfect_square(sum_seq_squares(i, state.k))
              acc
            })
          let bench_end = current_time()
          let elapsed = bench_end - bench_start
          let per_iter = elapsed / state.n
          let cpu_estimate = per_iter * state.n
          io.println(
            "CPU ESTIMATED TIME: " <> int.to_string(cpu_estimate) <> " ns",
          )
          io.println(
            "CPU TIME / REAL TIME ratio: "
            <> float.to_string(
              int.to_float(cpu_estimate) /. int.to_float(total_time),
            ),
          )
          actor.send(state.main_process, Completed)
          actor.stop()
        }
        False ->
          actor.continue(BossState(
            all_results,
            state.total_workers,
            done_count,
            state.start_ns,
            state.n,
            state.k,
            state.main_process,
          ))
      }
    }
  }
}

pub fn spawn_workers(
  segments: List(#(Int, Int)),
  seq_len: Int,
  boss: Subject(BossMessage),
) {
  case segments {
    [] -> Nil
    [head, ..tail] -> {
      let #(start, stop) = head
      let assert Ok(worker) =
        actor.new(Nil)
        |> actor.on_message(worker_handler)
        |> actor.start()
      actor.send(worker.data, RunSegment(start, stop, seq_len, boss))
      spawn_workers(tail, seq_len, boss)
    }
  }
}

pub fn divide_segments(limit: Int, seg_size: Int) -> List(#(Int, Int)) {
  case limit < seg_size {
    True -> [#(1, limit)]
    False -> do_divide(1, limit, limit / seg_size, []) |> list.reverse()
  }
}

fn do_divide(
  current: Int,
  max_val: Int,
  seg_size: Int,
  acc: List(#(Int, Int)),
) -> List(#(Int, Int)) {
  case current > max_val {
    True -> acc
    False -> {
      let end = int.min(current + seg_size - 1, max_val)
      let new_acc = [#(current, end), ..acc]
      do_divide(end + 1, max_val, seg_size, new_acc)
    }
  }
}

pub fn main() {
  // let n: upper bound of the range .
  // let k: length of the sequence.
  // let seg_size: size of each chunk assigned to a worker.
  let args = argv.load().arguments

  let limit = case list.first(args) {
    Ok(s) ->
      case int.parse(s) {
        Ok(v) -> v
        Error(_) -> 0
      }
    Error(_) -> 0
  }

  let seq_len = case list.drop(args, 1) |> list.first() {
    Ok(s) ->
      case int.parse(s) {
        Ok(v) -> v
        Error(_) -> 0
      }
    Error(_) -> 0
  }

  let seg_size = case list.drop(args, 2) |> list.first() {
    Ok(s) ->
      case int.parse(s) {
        Ok(v) -> v
        Error(_) -> 0
      }
    Error(_) -> 0
  }

  // let seg_size = case list.drop(args, 2) |> list.first() {
  //   Ok(s) ->
  //     case int.parse(s) {
  //       Ok(v) -> v
  //       Error(_) -> 10
  //     }
  //   Error(_) -> 10
  // }

  let main_subject = process.new_subject()

  let assert Ok(controller) =
    actor.new(BossState([], 0, 0, 0, limit, seq_len, main_subject))
    |> actor.on_message(boss_handler)
    |> actor.start()

  let ctrl_subject = controller.data
  actor.send(
    ctrl_subject,
    Launch(limit, seq_len, seg_size, ctrl_subject, main_subject),
  )

  let assert Ok(_) = process.receive(main_subject, 1_000_000_000)
}
