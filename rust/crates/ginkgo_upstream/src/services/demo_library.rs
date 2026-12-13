//! Synthetic booking.lib snapshot compiled from the shared fixtures.
use crate::{
    codecs::{
        library::{self, LibraryArea, LibraryBooking, LibrarySeat, LibrarySlot, LibraryVenue},
        library_qr::{self, ParsedQrInput},
    },
    AppError,
};
use ginkgo_domain::features::library::{LibraryQrKind, LibraryQrResolution};
use serde_json::Value;

pub struct DemoLibrary {
    pub venues: Vec<LibraryVenue>,
    pub areas: Vec<LibraryArea>,
    pub slots: Vec<LibrarySlot>,
    pub seats: Vec<LibrarySeat>,
    pub bookings: Vec<LibraryBooking>,
}

fn data(name: &str) -> Result<Value, AppError> {
    let fixture: Value = match name {
        "venues" => serde_json::from_str(include_str!(
            "../../../../../fixtures/library/venues-normal-v1.json"
        )),
        "areas" => serde_json::from_str(include_str!(
            "../../../../../fixtures/library/areas-normal-v1.json"
        )),
        "slots" => serde_json::from_str(include_str!(
            "../../../../../fixtures/library/slots-normal-v1.json"
        )),
        "seats" => serde_json::from_str(include_str!(
            "../../../../../fixtures/library/seats-normal-v1.json"
        )),
        _ => serde_json::from_str(include_str!(
            "../../../../../fixtures/library/bookings-normal-v1.json"
        )),
    }
    .map_err(|_| AppError::changed())?;
    fixture
        .get("input")
        .and_then(|input| input.get("data"))
        .cloned()
        .ok_or_else(AppError::changed)
}

pub fn load() -> Result<DemoLibrary, AppError> {
    Ok(DemoLibrary {
        venues: library::parse_venues(&data("venues")?)?,
        areas: library::parse_areas(&data("areas")?)?,
        slots: library::parse_slots(&data("slots")?)?,
        seats: library::parse_seats(&data("seats")?)?,
        bookings: library::parse_bookings(&data("bookings")?)?,
    })
}

pub fn resolve_qr(raw: &str) -> Result<LibraryQrResolution, AppError> {
    let (area_id, seat_id) = match library_qr::parse_qr_input(raw) {
        ParsedQrInput::BookIsbn(isbn) => return Ok(LibraryQrResolution::isbn(isbn)),
        ParsedQrInput::Unsupported => return Ok(LibraryQrResolution::unsupported()),
        ParsedQrInput::ShortSeatCode(_) => ("a1".to_owned(), "s1".to_owned()),
        ParsedQrInput::DirectSeat { area_id, seat_id } => (area_id, seat_id),
    };
    let library = load()?;
    let area_name = library
        .areas
        .iter()
        .find(|area| area.id == area_id)
        .or_else(|| library.areas.first())
        .map(|area| area.name.clone());
    let seat = library
        .seats
        .iter()
        .find(|seat| seat.id == seat_id)
        .or_else(|| library.seats.first())
        .cloned();
    let default_slot_id = library.slots.first().map(|slot| slot.id.clone());
    Ok(LibraryQrResolution {
        kind: LibraryQrKind::LibrarySeat,
        isbn: None,
        area_id: Some(area_id),
        area_name,
        seat_id: Some(seat_id),
        seat,
        slots: library.slots,
        default_slot_id,
        matched_booking: None,
        active_bookings: library.bookings,
        message: "演示模式座位预览".into(),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn demo_library_matches_the_shared_fixtures() {
        let library = load().expect("demo library");
        assert_eq!(library.venues.len(), 2);
        assert_eq!(library.areas.len(), 2);
        assert_eq!(library.slots.len(), 2);
        assert_eq!(library.seats.len(), 2);
        assert_eq!(library.bookings.len(), 2);
    }
}
