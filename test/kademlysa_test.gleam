import dht/bucket
import dht/contact.{type Contact}
import dht/id
import dht/routing_table
import gleam/bit_array
import gleam/crypto
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/order
import gleam/result
import gleam/string
import gleeunit

pub fn main() -> Nil {
  gleeunit.main()
}

// ============================================================================
// Test Helper Functions
// ============================================================================

fn create_test_contact(from hash: String, with address: String) -> Contact {
  let hash = string.pad_start(hash, to: 40, with: "0")
  let assert Ok(id) = id.parse_hashed(hash)
  contact.new(id, address, None)
}

// ============================================================================
// Bucket Module Tests
// ============================================================================

pub fn bucket_add_duplicate_contact_test() {
  let bucket = bucket.new(bucket_size: 3)
  let assert Ok(id) =
    id.parse_hashed("0000000000000000000000000000000000000000")
  let contact1 = contact.new(id, "addr1", None)
  let contact2 = contact.new(id, "addr2", None)

  let bucket =
    bucket
    |> bucket.add_contact(contact1)
    |> bucket.add_contact(contact2)

  let assert [contact] = bucket.list_contacts(bucket)
  assert contact.address == "addr2"
}

pub fn bucket_add_contact_when_full_test() {
  let bucket = bucket.new(bucket_size: 2)
  let assert Ok(id1) =
    id.parse_hashed("0000000000000000000000000000000000000000")
  let assert Ok(id2) =
    id.parse_hashed("0000000000000000000000000000000000000001")
  let assert Ok(id3) =
    id.parse_hashed("0000000000000000000000000000000000000002")

  let contact1 = contact.new(id1, "addr1", None)
  let contact2 = contact.new(id2, "addr2", None)
  let contact3 = contact.new(id3, "addr3", None)

  let bucket =
    bucket
    |> bucket.add_contact(contact1)
    |> bucket.add_contact(contact2)
    |> bucket.add_contact(contact3)

  // Should not add contact when bucket is full
  assert list.length(bucket.list_contacts(bucket)) == 2
}

pub fn bucket_remove_contact_test() {
  let bucket = bucket.new(bucket_size: 3)
  let assert Ok(id1) =
    id.parse_hashed("0000000000000000000000000000000000000000")
  let assert Ok(id2) =
    id.parse_hashed("0000000000000000000000000000000000000001")
  let contact1 = contact.new(id1, "addr1", None)
  let contact2 = contact.new(id2, "addr2", None)

  let bucket =
    bucket
    |> bucket.add_contact(contact1)
    |> bucket.add_contact(contact2)
    |> bucket.remove_contact(id1)

  assert list.length(bucket.list_contacts(bucket)) == 1
  let assert [contact] = bucket.list_contacts(bucket)
  assert contact.id == id2
}

pub fn bucket_remove_nonexistent_contact_test() {
  let bucket = bucket.new(bucket_size: 3)
  let assert Ok(id1) =
    id.parse_hashed("0000000000000000000000000000000000000000")
  let assert Ok(id2) =
    id.parse_hashed("0000000000000000000000000000000000000001")
  let contact1 = contact.new(id1, "addr1", None)

  let bucket =
    bucket.add_contact(bucket, contact1)
    |> bucket.remove_contact(id2)

  // Should remain unchanged when removing non-existent contact
  assert list.length(bucket.list_contacts(bucket)) == 1
}

pub fn bucket_set_contact_distance_test() {
  let bucket = bucket.new(bucket_size: 3)
  let assert Ok(id1) =
    id.parse_hashed("0000000000000000000000000000000000000000")
  let assert Ok(id2) =
    id.parse_hashed("0000000000000000000000000000000000000001")
  let assert Ok(target_id) =
    id.parse_hashed("00000000000000000000000000000000000000FF")

  let contact1 = contact.new(id1, "addr1", None)
  let contact2 = contact.new(id2, "addr2", None)

  let bucket =
    bucket.add_contact(bucket, contact1)
    |> bucket.add_contact(contact2)
    |> bucket.set_contact_distance(target_id)

  // All contacts should now have distance set
  bucket.list_contacts(bucket)
  |> list.each(fn(contact) {
    let assert Some(_) = contact.distance
  })
}

// ============================================================================
// ID Module Tests
// ============================================================================

pub fn id_distance_to_test() {
  let assert Ok(id1) =
    id.parse_hashed("0000000000000000000000000000000000000000")
  let assert Ok(id2) =
    id.parse_hashed("0000000000000000000000000000000000000001")

  let distance_12 = id.distance_to(id1, id2)

  // Distance should be symmetric
  let distance_21 = id.distance_to(id2, id1)
  assert id.compare(distance_12, distance_21) == order.Eq
}

pub fn parse_hashed_test() {
  let all_bytes =
    list.range(0, 0xFF)
    |> list.map(int.to_base16)
    |> list.map(string.pad_start(_, to: 2, with: "0"))
  let prefix = "00000000000000000000000000000000000000"

  let all_bytes_as_hash = list.map(all_bytes, fn(b) { prefix <> b })

  list.each(all_bytes_as_hash, fn(hash) {
    let assert Ok(_) = id.parse_hashed(hash)
  })
}

pub fn parse_hashed_sha1s_test() {
  let seeds =
    list.range(0, 100_000)
    |> list.map(int.to_base16)
    |> list.map(bit_array.from_string)

  let sha1s =
    list.map(seeds, crypto.hash(crypto.Sha1, _))
    |> list.map(bit_array.base16_encode)

  let all_succeeded =
    list.all(sha1s, fn(hash) { id.parse_hashed(hash) |> result.is_ok })
  assert all_succeeded
}

// ============================================================================
// Routing Table Module Tests
// ============================================================================

pub fn routing_table_add_contact_test() {
  let assert Ok(me_id) =
    id.parse_hashed("00000000000000000000000000000000000074C0")
  let me_contact = contact.new(me_id, "me_addr", None)
  let routing_table = routing_table.new(me_contact, bucket_size: 8)

  // Should not add self as contact
  let assert [] = routing_table.find_closest_contacts(routing_table, me_id, 10)
}

pub fn routing_table_find_closest_contacts_basic_test() {
  let me_contact = create_test_contact("100", "me_addr")
  let routing_table = routing_table.new(me_contact, bucket_size: 8)

  // Add contacts with different distances
  let contact1 = create_test_contact("101", "addr1")
  let contact2 = create_test_contact("102", "addr2")
  let contact3 = create_test_contact("103", "addr3")

  let routing_table =
    routing_table
    |> routing_table.add_contact(contact1)
    |> routing_table.add_contact(contact2)
    |> routing_table.add_contact(contact3)

  // Find closest contacts to a target
  let assert Ok(target_id) =
    id.parse_hashed("0000000000000000000000000000000000000101")
  // Same as contact1
  let closest = routing_table.find_closest_contacts(routing_table, target_id, 2)

  // Should find contacts, with contact1 being closest (same ID)
  assert list.length(closest) > 0
  let assert [first_contact, ..] = closest
  assert first_contact.id == contact1.id
}

pub fn routing_table_find_closest_contacts_empty_bucket_test() {
  let me_contact = create_test_contact("FFFF", "me_addr")
  let routing_table = routing_table.new(me_contact, bucket_size: 8)

  // Add contacts to different buckets
  let contact1 = create_test_contact("FF", "addr1")
  let contact2 = create_test_contact("FF0000", "addr2")

  let routing_table =
    routing_table
    |> routing_table.add_contact(contact1)
    |> routing_table.add_contact(contact2)

  // Target a bucket that might be empty
  let assert Ok(target_id) =
    id.parse_hashed("0000000000000000000000000000000000FF0001")

  let closest =
    routing_table.find_closest_contacts(routing_table, target_id, 5)
    |> list.map(fn(c) { c.id })

  assert closest == [contact2.id, contact1.id]
}

pub fn routing_table_find_closest_contacts_distance_ordering_test() {
  let me_contact = create_test_contact("100", "me_addr")
  let routing_table = routing_table.new(me_contact, bucket_size: 8)

  // Create contacts with different IDs
  let contact1 = create_test_contact("FFFF000000000000000", "addr1")
  let contact2 = create_test_contact("0000000000000010200", "addr2")
  let contact3 = create_test_contact("000000000ED00000000", "addr3")

  let routing_table =
    routing_table
    |> routing_table.add_contact(contact1)
    |> routing_table.add_contact(contact2)
    |> routing_table.add_contact(contact3)

  // Target the same ID as me to test distance calculation
  let target_id = me_contact.id
  let closest = routing_table.find_closest_contacts(routing_table, target_id, 3)

  // Should be ordered by distance (closest first) and contain all contacts
  let assert [closest1, closest2, closest3] = closest

  assert closest1.id == contact2.id
  assert closest2.id == contact3.id
  assert closest3.id == contact1.id
}

// ============================================================================
// Integration Tests
// ============================================================================

pub fn dht_integration_test() {
  // Create a small DHT network using deterministic IDs
  let node1_contact = create_test_contact("1001", "192.168.1.1:8080")
  let node2_contact = create_test_contact("1002", "192.168.1.2:8080")
  let node3_contact = create_test_contact("1003", "192.168.1.3:8080")

  let table1 = routing_table.new(node1_contact, bucket_size: 8)
  let table2 = routing_table.new(node2_contact, bucket_size: 8)
  let table3 = routing_table.new(node3_contact, bucket_size: 8)

  // Add nodes to the network
  let table1 = table1 |> routing_table.add_contact(node2_contact)
  let table2 = table2 |> routing_table.add_contact(node3_contact)
  let table3 = table3 |> routing_table.add_contact(node1_contact)

  // Test finding closest nodes
  let assert Ok(target_id) =
    id.parse_hashed("0000000000000000000000000000000000001005")
  let assert [closest_node] =
    routing_table.find_closest_contacts(table1, target_id, 2)
  let assert [closest_node] =
    routing_table.find_closest_contacts(table2, closest_node.id, 2)
  let assert [closest_node] =
    routing_table.find_closest_contacts(table3, closest_node.id, 2)

  assert closest_node.id == node1_contact.id
}
