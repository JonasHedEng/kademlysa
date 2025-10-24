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
// mod bucket_test {
//     use super::Contact;
//     use super::ID;
//     use super::{Bucket, BucketTrait};

//     #[test]
//     fn contact_conflict() {

//         let same_id = ID::new_random_id();

//         let c1 = Contact::new(
//             ID::new_random_id(),
//             String::from("192.168.0.116:6666"),
//             None );
//         let c2 = Contact::new(
//             same_id,
//             String::from("192.168.0.117:7777"),
//             None );
//         let c3 = Contact::new(
//             ID::new_random_id(),
//             String::from("192.168.0.118:8888"),
//             None );
//         let c4 = Contact::new(
//             same_id,
//             String::from("192.168.0.117:7777"),
//             None );

//         let mut bucket = Bucket::new();
//         bucket.add_contact(c1);
//         bucket.add_contact(c2);
//         bucket.add_contact(c3);
//         assert_eq!(bucket.len(), 3);
//         println!("Bucket: {}", bucket.to_string());

//         bucket.add_contact(c4);
//         assert_eq!(bucket.len(), 3);
//         println!("Bucket: {}", bucket.to_string());

//     }

//     #[test]
//     fn set_distance() {
//         let id = ID::new_random_id();
//         let c = Contact::new(id, String::from(""), None);
//         let target = ID::new_random_id();

//         let mut bucket = Bucket::new();
//         bucket.add_contact(c);
//         bucket.set_contact_distance_to(target);

//         let cc = &bucket.get_contacts()[0];
//         assert_eq!(cc.get_distance(), Some(id.distance_to(target)));
//     }

//     #[test]
//     fn removal() {
//         let id = ID::new_random_id();
//         let c = Contact::new(id, String::from(""), None);

//         let mut bucket = Bucket::new();
//         bucket.add_contact(c);
//         bucket.remove_contact(id);

//         assert_eq!(bucket.len(), 0);
//     }
// }
