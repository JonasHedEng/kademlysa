import dht/contact.{type Contact}
import dht/id.{type Id}
import gleam/list

pub opaque type Bucket {
  Bucket(contacts: List(Contact), max_size: Int)
}

pub fn new(bucket_size max_size: Int) {
  Bucket(contacts: [], max_size:)
}

pub fn add_contact(bucket: Bucket, contact: Contact) -> Bucket {
  let #(found, contacts) =
    list.fold(bucket.contacts, #(False, []), fn(acc, known_contact) {
      let #(found, known_contacts) = acc
      case known_contact.id == contact.id {
        True -> #(True, known_contacts)
        False -> #(found, [known_contact, ..known_contacts])
      }
    })

  let contacts = list.reverse(contacts)

  case found {
    True -> Bucket(contacts: [contact, ..contacts], max_size: bucket.max_size)
    False ->
      case list.length(bucket.contacts) < bucket.max_size {
        True ->
          Bucket(contacts: [contact, ..contacts], max_size: bucket.max_size)
        False -> bucket
      }
  }
}

pub fn remove_contact(bucket: Bucket, id: Id) -> Bucket {
  let contacts =
    list.filter(bucket.contacts, fn(known_contact) { known_contact.id != id })

  Bucket(contacts:, max_size: bucket.max_size)
}

pub fn set_contact_distance(bucket: Bucket, to target: Id) {
  let contacts = list.map(bucket.contacts, contact.set_distance(_, target))

  Bucket(contacts:, max_size: bucket.max_size)
}

pub fn list_contacts(bucket: Bucket) -> List(Contact) {
  bucket.contacts
}
