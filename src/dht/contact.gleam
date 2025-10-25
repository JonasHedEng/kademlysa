import dht/id.{type Id}
import gleam/option.{type Option, None, Some}
import gleam/order.{type Order}

/// A contact in the DHT network.
///
/// Contains the node's ID, network address, and optionally the distance to another node.
pub type Contact {
  Contact(id: Id, address: String, distance: Option(Id))
}

/// Creates a new contact with the given ID and address.
///
/// If another ID is provided, calculates the distance between the two IDs.
///
/// ```gleam
/// let contact = new(my_id, "192.168.1.1:8080", Some(target_id))
/// ```
pub fn new(id: Id, address: String, other_id: Option(Id)) -> Contact {
  let distance = case other_id {
    Some(other) -> Some(id.distance_to(id, other))
    None -> None
  }

  Contact(id:, address:, distance:)
}

/// Calculates and updates the distance field of a contact to the given ID.
///
/// ```gleam
/// let updated_contact = set_distance(contact, target_id)
/// ```
pub fn set_distance(contact: Contact, to other_id: Id) -> Contact {
  let distance = Some(id.distance_to(contact.id, other_id))
  Contact(..contact, distance:)
}

/// Compares two contacts by their distance.
///
/// Contacts with no distance are considered greater than those with a distance.
pub fn compare(self: Contact, other: Contact) -> Order {
  case self.distance, other.distance {
    Some(s), Some(o) -> id.compare(s, o)
    None, None -> order.Eq
    None, _ -> order.Gt
    _, None -> order.Lt
  }
}
