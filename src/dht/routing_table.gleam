import dht/bucket.{type Bucket}
import dht/contact.{type Contact}
import dht/id.{type Id}
import gleam/bool
import gleam/dict.{type Dict}
import gleam/list
import gleam/result

const number_of_buckets = 160

/// A routing table for organizing contacts by distance in the DHT network.
pub opaque type RoutingTable {
  RoutingTable(me: Contact, buckets: Dict(Int, Bucket))
}

/// Creates a new routing table for the given contact with the specified bucket size.
///
/// ```gleam
/// let routing_table = new(my_contact, bucket_size: 20)
/// ```
pub fn new(me: Contact, bucket_size bucket_size: Int) -> RoutingTable {
  let buckets =
    list.range(0, to: number_of_buckets - 1)
    |> list.map(fn(bucket_index) { #(bucket_index, bucket.new(bucket_size:)) })
    |> dict.from_list

  RoutingTable(me: me, buckets: buckets)
}

/// Adds a contact to the routing table.
///
/// The contact is added to the appropriate bucket based on its distance from this node.
/// Does nothing if the contact has the same ID as this node.
///
/// ```gleam
/// let updated_table = add_contact(routing_table, contact)
/// ```
pub fn add_contact(
  routing_table: RoutingTable,
  contact: Contact,
) -> RoutingTable {
  use <- bool.guard(routing_table.me.id == contact.id, routing_table)
  use bucket <- update_bucket(routing_table, contact.id)

  bucket.add_contact(bucket, contact)
}

/// Removes a contact with the given ID from the routing table.
///
/// ```gleam
/// let updated_table = remove_contact(routing_table, contact_id)
/// ```
pub fn remove_contact(routing_table: RoutingTable, id: Id) -> RoutingTable {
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

/// Finds the closest contacts to the target ID.
///
/// Returns up to the specified count of contacts, searching in adjacent buckets
/// if the primary bucket doesn't contain enough contacts.
///
/// ```gleam
/// let closest = find_closest_contacts(routing_table, target_id, 8)
/// ```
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

  let earlier_index = bucket_index - bucket_index_offset
  let later_index = bucket_index + bucket_index_offset
  let bucket_indices_are_out_of_bounds =
    bool.and(earlier_index < 0, later_index >= number_of_buckets)

  let collect_candidates = fn() {
    contact_candidates |> list.sort(contact.compare) |> list.take(count)
  }

  case list.length(contact_candidates) {
    num_candidates if num_candidates >= count -> collect_candidates()
    _ if bucket_indices_are_out_of_bounds -> collect_candidates()

    _ -> {
      let earlier_contacts = get_distanced_contacts(earlier_index)
      let later_contacts = get_distanced_contacts(later_index)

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

fn calculate_bucket_index(routing_table: RoutingTable, other_id: Id) -> Int {
  let distance = id.distance_to(other_id, routing_table.me.id)
  let max_index = dict.size(routing_table.buckets) - 1

  max_index - id.most_significant_set_bit(distance)
}
