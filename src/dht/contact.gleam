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
// mod test_contact {
//     use super::ID;
//     use super::Contact;
//     use super::ContactCandidates;
//     use super::CCTrait;

//     #[test]
//     fn test_string_conversion() {
//         let id = ID::new_random_id();
//         let address = String::from("192.168.99.100:2345");
//         let contact = Contact::new(id, address.clone(), None);

//         assert_eq!(address, contact.get_address().to_string());
//     }

//     #[test]
//     fn sort_test() {
//         let mut cc = ContactCandidates::new();

//         let targt = "00000000000000000000009876543210000AAAAA";
//         let targt = ID::from_string(targt.to_string());

//         let small = "00000000000000000000000000000000000AAAAA";
//         let middl = "000000000000000123456789ABCDE000000AAAAA";
//         let large = "00123FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF";

//         let sml = ID::from_string(small.to_string());
//         let mdl = ID::from_string(middl.to_string());
//         let lrg = ID::from_string(large.to_string());

//         let first = Contact::new(sml.clone(), "".to_string(), None);
//         let secnd = Contact::new(mdl.clone(), "".to_string(), None);
//         let third = Contact::new(lrg.clone(), "".to_string(), None);

//         cc.push(secnd);
//         cc.push(third);
//         cc.push(first);

//         for c in &mut cc {
//             c.set_distance_to(targt.clone());
//         }

//         cc.sort();

//         assert!(cc.get_contacts(20)[0].get_id() == sml);
//         assert!(cc.get_contacts(20)[1].get_id() == mdl);
//         assert!(cc.get_contacts(20)[2].get_id() == lrg);
//     }
// }
