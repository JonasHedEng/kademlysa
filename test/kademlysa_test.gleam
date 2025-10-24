import dht/bucket
import dht/contact
import dht/id
import dht/routing_table
import gleam/dict
import gleam/int
import gleam/list
import gleam/option.{None, Some}
import gleam/order.{Eq}
import gleeunit

pub fn main() -> Nil {
  gleeunit.main()
}

// ============================================================================
// Bucket Module Tests
// ============================================================================

pub fn bucket_add_duplicate_contact_test() {
  let bucket = bucket.new(bucket_size: 3)
  let id = id.from_string("id1")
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
  let id1 = id.from_string("id1")
  let id2 = id.from_string("id2")
  let id3 = id.from_string("id3")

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
  let id1 = id.from_string("id1")
  let id2 = id.from_string("id2")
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
  let id1 = id.from_string("id1")
  let id2 = id.from_string("id2")
  let contact1 = contact.new(id1, "addr1", None)

  let bucket =
    bucket.add_contact(bucket, contact1)
    |> bucket.remove_contact(id2)

  // Should remain unchanged when removing non-existent contact
  assert list.length(bucket.list_contacts(bucket)) == 1
}

pub fn bucket_set_contact_distance_test() {
  let bucket = bucket.new(bucket_size: 3)
  let id1 = id.from_string("id1")
  let id2 = id.from_string("id2")
  let target_id = id.from_string("target")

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

pub fn id_from_string_test() {
  let id1 = id.from_string("test")
  let id2 = id.from_string("test")
  let id3 = id.from_string("different")

  assert id.compare(id1, id2) == Eq
  assert id.compare(id1, id3) != Eq
}

pub fn id_distance_to_test() {
  let id1 = id.from_string("0000000000000000000000000000000000000000")
  let id2 = id.from_string("0000000000000000000000000000000000000001")

  let distance_12 = id.distance_to(id1, id2)

  // Distance should be symmetric
  let distance_21 = id.distance_to(id2, id1)
  assert id.compare(distance_12, distance_21) == Eq
}

// ============================================================================
// Routing Table Module Tests
// ============================================================================

pub fn routing_table_new_test() {
  let me_id = id.from_string("me")
  let me_contact = contact.new(me_id, "me_addr", None)
  let routing_table =
    routing_table.new(me_contact, number_of_buckets: 8, bucket_size: 8)

  assert routing_table.me == me_contact
  assert dict.size(routing_table.buckets) == 8
}

pub fn routing_table_add_contact_test() {
  let me_id = id.from_string("me")
  let me_contact = contact.new(me_id, "me_addr", None)
  let routing_table =
    routing_table.new(me_contact, number_of_buckets: 8, bucket_size: 8)

  // Should not add self as contact
  let assert [] = routing_table.find_closest_contacts(routing_table, me_id, 10)
}

// ============================================================================
// Integration Tests
// ============================================================================

pub fn dht_integration_test() {
  // Create a small DHT network
  let node1_id = id.from_string("node1")
  let node1_contact = contact.new(node1_id, "192.168.1.1:8080", None)

  let node2_id = id.from_string("node2")
  let node2_contact = contact.new(node2_id, "192.168.1.2:8080", None)

  let node3_id = id.from_string("node3")
  let node3_contact = contact.new(node3_id, "192.168.1.3:8080", None)

  let table1 =
    routing_table.new(node1_contact, number_of_buckets: 8, bucket_size: 8)
  let table2 =
    routing_table.new(node2_contact, number_of_buckets: 8, bucket_size: 8)
  let table3 =
    routing_table.new(node3_contact, number_of_buckets: 8, bucket_size: 8)

  // Add nodes to the network
  let table1 = table1 |> routing_table.add_contact(node2_contact)
  let table2 = table2 |> routing_table.add_contact(node3_contact)
  let table3 = table3 |> routing_table.add_contact(node1_contact)

  // Test finding closest nodes
  let assert [closest_node] =
    routing_table.find_closest_contacts(table1, id.from_string("target"), 2)
  let assert [closest_node] =
    routing_table.find_closest_contacts(table2, closest_node.id, 2)
  let assert [closest_node] =
    routing_table.find_closest_contacts(table3, closest_node.id, 2)

  assert closest_node.id == node1_id
}

pub fn dht_large_network_simulation_test() {
  // Simulate a larger network with multiple nodes
  let my_id = id.from_string("my_node")
  let my_contact = contact.new(my_id, "192.168.1.100:8080", None)
  let routing_table =
    routing_table.new(my_contact, number_of_buckets: 160, bucket_size: 20)

  // Add many nodes with different IDs
  let add_node = fn(table, node_num) {
    let node_id = id.from_string("node_" <> int.to_string(node_num))
    let node_contact =
      contact.new(
        node_id,
        "192.168.1." <> int.to_string(node_num) <> ":8080",
        None,
      )
    routing_table.add_contact(table, node_contact)
  }

  let final_table = list.fold(list.range(1, to: 50), routing_table, add_node)

  // Test finding closest nodes to various targets
  let test_targets = [
    id.from_string("target1"),
    id.from_string("target2"),
    id.from_string("target3"),
  ]

  list.each(test_targets, fn(target) {
    let closest = routing_table.find_closest_contacts(final_table, target, 5)
    // Should find some nodes for each target
    assert list.length(closest) > 0
  })
}
