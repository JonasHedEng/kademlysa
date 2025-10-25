import gleam/bit_array
import gleam/bool
import gleam/crypto
import gleam/int
import gleam/list
import gleam/order.{type Order}
import gleam/result
import gleam/string

const id_length = 20

/// An identifier used in the DHT network.
pub opaque type Id {
  Id(hash: BitArray)
}

/// Creates an ID from a 20-byte hash.
///
/// Returns an error if the hash is not exactly 20 bytes long.
///
/// ```gleam
/// let assert Ok(id) = from_hash(hash_bytes)
/// ```
pub fn from_hash(hash: BitArray) -> Result(Id, Nil) {
  case hash {
    <<_bytes:bytes-size(id_length)>> -> Ok(Id(hash:))
    _ -> Error(Nil)
  }
}

/// Expects a 20 byte hex encoded string (length 40)
///
/// ```gleam
/// let assert Ok(id) = parse_hashed("0102030405060708090A0B0C0D0E0F1011121314")
/// ```
pub fn parse_hashed(hash: String) -> Result(Id, Nil) {
  use <- bool.guard(string.length(hash) != 2 * id_length, Error(Nil))
  bit_array.base16_decode(hash) |> result.try(from_hash)
}

/// Creates a new random ID using SHA-1 hash of random bytes.
///
/// ```gleam
/// let id = new_random_id()
/// ```
pub fn new_random_id() {
  let bytes = crypto.strong_random_bytes(id_length)
  let hash = crypto.hash(crypto.Sha1, bytes)
  Id(hash:)
}

/// Calculates the XOR distance between two IDs.
///
/// ```gleam
/// let distance = distance_to(id1, id2)
/// ```
pub fn distance_to(a: Id, b: Id) -> Id {
  do_distance_to(a.hash, b.hash, [])
}

fn do_distance_to(a, b, acc) -> Id {
  case a, b {
    <<>>, <<>> -> {
      let distance = acc |> list.reverse |> bit_array.concat
      Id(distance)
    }
    <<a_byte, a_rest:bits>>, <<b_byte, b_rest:bits>> -> {
      let distance_byte = int.bitwise_exclusive_or(a_byte, b_byte)
      do_distance_to(a_rest, b_rest, [<<distance_byte>>, ..acc])
    }
    _, _ ->
      panic as {
          "invalid id(s): " <> string.inspect(a) <> " | " <> string.inspect(b)
        }
  }
}

pub fn most_significant_set_bit(of id: Id) -> Int {
  do_most_significant_set_bit(id.hash, 0)
}

fn do_most_significant_set_bit(bytes: BitArray, index: Int) -> Int {
  case bytes {
    <<0:8, rest:bits>> -> {
      do_most_significant_set_bit(rest, index + 8)
    }
    <<1:1, _:bits>> -> {
      index
    }
    <<0:1, 1:1, _:bits>> -> {
      index + 1
    }
    <<0:2, 1:1, _:bits>> -> {
      index + 2
    }
    <<0:3, 1:1, _:bits>> -> {
      index + 3
    }
    <<0:4, 1:1, _:bits>> -> {
      index + 4
    }
    <<0:5, 1:1, _:bits>> -> {
      index + 6
    }
    <<0:6, 1:1, _:bits>> -> {
      index + 6
    }
    <<0:7, 1:1, _:bits>> -> {
      index + 7
    }
    _ -> 8 * id_length - 1
  }
}

/// Compares two IDs lexicographically.
pub fn compare(self: Id, other: Id) -> Order {
  bit_array.compare(self.hash, other.hash)
}
