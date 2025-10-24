import dht/id.{type Id}
import gleam/option.{type Option, None, Some}
import gleam/order.{type Order}

pub type Contact {
  Contact(id: Id, address: String, distance: Option(Id))
}

pub fn new(id: Id, address: String, other_id: Option(Id)) -> Contact {
  let distance = case other_id {
    Some(other) -> Some(id.distance_to(id, other))
    None -> None
  }

  Contact(id:, address:, distance:)
}

pub fn set_distance(contact: Contact, to other_id: Id) -> Contact {
  let distance = Some(id.distance_to(contact.id, other_id))
  Contact(..contact, distance:)
}

pub fn compare(self: Contact, other: Contact) -> Order {
  case self.distance, other.distance {
    Some(s), Some(o) -> id.compare(s, o)
    None, None -> order.Eq
    None, _ -> order.Gt
    _, None -> order.Lt
  }
}
