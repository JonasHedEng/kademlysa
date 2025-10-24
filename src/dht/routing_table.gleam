import dht/bucket.{type Bucket}
import dht/contact.{type Contact}
import dht/id.{type Id}
import gleam/bool
import gleam/dict.{type Dict}
import gleam/list
import gleam/result

pub type RoutingTable {
  RoutingTable(me: Contact, buckets: Dict(Int, Bucket))
}

pub fn new(
  me: Contact,
  number_of_buckets number_of_buckets: Int,
  bucket_size bucket_size: Int,
) -> RoutingTable {
  let buckets =
    list.range(0, to: number_of_buckets - 1)
    |> list.map(fn(bucket_index) { #(bucket_index, bucket.new(bucket_size:)) })
    |> dict.from_list

  RoutingTable(me: me, buckets: buckets)
}

pub fn add_contact(routing_table: RoutingTable, contact: Contact) {
  use <- bool.guard(routing_table.me.id == contact.id, routing_table)
  use bucket <- update_bucket(routing_table, contact.id)

  bucket.add_contact(bucket, contact)
}

pub fn remove_contact(routing_table: RoutingTable, id: Id) {
  use bucket <- update_bucket(routing_table, id)

  bucket.remove_contact(bucket, id)
}

fn update_bucket(routing_table, id, f: fn(Bucket) -> Bucket) -> RoutingTable {
  let bucket_index = calculate_bucket_index(routing_table, id)

  let assert Ok(bucket) = routing_table.buckets |> dict.get(bucket_index)
  let updated_bucket = f(bucket)

  let buckets = dict.insert(routing_table.buckets, bucket_index, updated_bucket)
  RoutingTable(..routing_table, buckets:)
}

pub fn find_closest_contacts(
  routing_table,
  target: Id,
  count: Int,
) -> List(Contact) {
  let bucket_index = calculate_bucket_index(routing_table, target)
  let bucket = routing_table.buckets |> dict.get(bucket_index)

  let contact_candidates =
    bucket
    |> result.map(bucket.set_contact_distance(_, target))
    |> result.map(bucket.list_contacts)
    |> result.unwrap([])

  collect_adjacent_contacts(
    routing_table,
    target,
    bucket_index,
    1,
    count,
    contact_candidates,
  )
}

fn collect_adjacent_contacts(
  routing_table: RoutingTable,
  target: Id,
  bucket_index: Int,
  bucket_index_offset: Int,
  count: Int,
  contact_candidates: List(Contact),
) -> List(Contact) {
  let get_distanced_contacts = fn(index) {
    case routing_table.buckets |> dict.get(index) {
      Ok(bucket) ->
        bucket.set_contact_distance(bucket, target) |> bucket.list_contacts
      Error(_) -> []
    }
  }

  case list.length(contact_candidates) {
    num_candidates if num_candidates >= count -> {
      contact_candidates |> list.sort(contact.compare) |> list.take(count)
    }
    _ -> {
      let earlier_contacts =
        get_distanced_contacts(bucket_index - bucket_index_offset)
      let later_contacts =
        get_distanced_contacts(bucket_index + bucket_index_offset)

      let contact_candidates =
        [contact_candidates, earlier_contacts, later_contacts] |> list.flatten

      collect_adjacent_contacts(
        routing_table,
        target,
        bucket_index,
        bucket_index_offset + 1,
        count,
        contact_candidates,
      )
    }
  }
}

// pub fn find_closest_contacts(&self, target: ID, count: usize) -> Vec<Contact> {

//     // Lambda for compressing the comparison
//     let comparison = | bi: usize, i: usize, cl: usize, c: usize | -> bool {
//         (bi as isize - i as isize >= 0 || bi + i < BUCKET_SIZE*8) && cl < c
//     };

//     let mut i = 0usize;
//     loop {
//         i += 1;

//         if !comparison(bucket_index, i, candidates.len(), count) {
//             break;
//         }

//         if bucket_index as isize - i as isize >= 0 {
//             bucket = self.buckets[bucket_index-i].clone();
//             bucket.set_contact_distance_to(target);
//             for c in bucket {
//                 candidates.push(*c.clone());
//             }
//         }

//         if bucket_index+i < BUCKET_SIZE*8 {
//             bucket = self.buckets[bucket_index+i].clone();
//             bucket.set_contact_distance_to(target);
//             for c in bucket {
//                 candidates.push(*c.clone());
//             }
//         }
//     }

//     if candidates.len() > 1 {
//         candidates.sort();
//     }

//     if count > candidates.len(){
//         count = candidates.len();
//     }

//     return candidates.get_contacts(count);
// }

fn calculate_bucket_index(routing_table: RoutingTable, other_id: Id) -> Int {
  let distance = id.distance_to(other_id, routing_table.me.id)
  let max_index = dict.size(routing_table.buckets) - 1

  max_index - id.most_significant_set_bit(distance)
}
