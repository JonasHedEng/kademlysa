import dht/contact.{type Contact}
import dht/id.{type Id}
import gleam/list

/// A bucket for storing contacts in the DHT routing table.
pub opaque type Bucket {
  Bucket(contacts: List(Contact), max_size: Int)
}

/// Creates a new empty bucket with the given maximum size.
///
/// ```gleam
/// let bucket = new(bucket_size: 20)
/// ```
pub fn new(bucket_size max_size: Int) {
  Bucket(contacts: [], max_size:)
}

/// Adds a contact to the bucket.
///
/// If the contact already exists, it is replaced. If the bucket is full and the
/// contact is new, the contact is not added.
///
/// ```gleam
/// let updated_bucket = add_contact(bucket, contact)
/// ```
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

/// Removes a contact with the given ID from the bucket.
pub fn remove_contact(bucket: Bucket, id: Id) -> Bucket {
  let contacts =
    list.filter(bucket.contacts, fn(known_contact) { known_contact.id != id })

  Bucket(contacts:, max_size: bucket.max_size)
}

/// Updates the distance field of all contacts in the bucket to the target ID.
pub fn set_contact_distance(bucket: Bucket, to target: Id) {
  let contacts = list.map(bucket.contacts, contact.set_distance(_, target))
  Bucket(contacts:, max_size: bucket.max_size)
}

/// Returns all contacts in the bucket.
pub fn list_contacts(bucket: Bucket) -> List(Contact) {
  bucket.contacts
}
