//! Assemble the unchanged multipart wire bytes in the owned payload allocation.
//! Reserve exactly the missing space for legacy byte callers or unusually large
//! form fields. Geometric Vec growth could otherwise double a 100 MiB file.
pub(super) fn wrap(mut payload: Vec<u8>, prefix: &[u8], trailer: &[u8]) -> Vec<u8> {
    payload.reserve_exact(prefix.len() + trailer.len());
    payload.extend_from_slice(prefix);
    payload.rotate_right(prefix.len());
    payload.extend_from_slice(trailer);
    payload
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn prefix_and_trailer_work_with_or_without_spare_capacity() {
        for n in [0, 1, 31, 4096, 65536] {
            let data = vec![255; n];
            let expected = [b"header".as_slice(), &data, b"end"].concat();
            assert_eq!(wrap(data.clone(), b"header", b"end"), expected);
            let mut reserved = Vec::with_capacity(n + 9);
            reserved.extend_from_slice(&data);
            let ptr = reserved.as_ptr();
            let body = wrap(reserved, b"header", b"end");
            assert_eq!(body, expected);
            assert_eq!(body.as_ptr(), ptr);
        }
    }
}
