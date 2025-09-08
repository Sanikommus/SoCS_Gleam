import gleam/io
import lukas

pub fn main() {
  // sum_seq_squares tests
  assert lukas.sum_seq_squares(3, 2) == 25
  assert lukas.sum_seq_squares(1, 24) == 4900
  assert lukas.sum_seq_squares(1, 2) == 5

  // perfect_square tests
  assert lukas.perfect_square(25) == True
  assert lukas.perfect_square(4900) == True
  assert lukas.perfect_square(5) == False

  assert lukas.perfect_square(lukas.sum_seq_squares(3, 2)) == True
  assert lukas.perfect_square(lukas.sum_seq_squares(1, 24)) == True
  assert lukas.perfect_square(lukas.sum_seq_squares(1, 2)) == False

  io.println("All tests passed! ✅")
}
