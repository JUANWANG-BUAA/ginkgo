//! Shared HTML entity decoding, tag stripping, ignored-block removal, and
//! lightweight nested HTML table parsing (pure Rust, zero external HTML deps).
use regex::Regex;
use std::sync::LazyLock;

static TAG_RE: LazyLock<Regex> = LazyLock::new(|| Regex::new(r"(?s)<[^>]*>").expect("tag regex"));

/// Single-pass O(N) HTML entity decoder.
///
/// Decodes `&amp;` in the same left-to-right pass as other named/numeric
/// entities so doubly-encoded strings such as `&amp;lt;` decode to `&lt;`
/// instead of `<`.
pub(crate) fn decode_entities(raw: &str) -> String {
    if !raw.contains('&') {
        return raw.to_owned();
    }
    let mut out = String::with_capacity(raw.len());
    let mut rest = raw;
    while let Some(idx) = rest.find('&') {
        out.push_str(&rest[..idx]);
        rest = &rest[idx..];
        let matched = if let Some(after) = rest.strip_prefix("&nbsp;") {
            out.push(' ');
            Some(after)
        } else if let Some(after) = rest.strip_prefix("&#160;") {
            out.push(' ');
            Some(after)
        } else if let Some(after) = rest.strip_prefix("&amp;") {
            out.push('&');
            Some(after)
        } else if let Some(after) = rest.strip_prefix("&lt;") {
            out.push('<');
            Some(after)
        } else if let Some(after) = rest.strip_prefix("&gt;") {
            out.push('>');
            Some(after)
        } else if let Some(after) = rest.strip_prefix("&quot;") {
            out.push('"');
            Some(after)
        } else if let Some(after) = rest.strip_prefix("&#39;") {
            out.push('\'');
            Some(after)
        } else if let Some(after) = rest.strip_prefix("&apos;") {
            out.push('\'');
            Some(after)
        } else {
            None
        };
        match matched {
            Some(after) => rest = after,
            None => {
                out.push('&');
                rest = &rest[1..];
            }
        }
    }
    out.push_str(rest);
    out
}

/// Strip HTML tags, decode entities in a single pass, and trim surrounding whitespace.
pub(crate) fn strip_tags_and_decode(raw: &str, tag_replacement: &str) -> String {
    let stripped = TAG_RE.replace_all(raw, tag_replacement);
    decode_entities(&stripped).trim().to_owned()
}

/// Collapse all ASCII/Unicode whitespace runs into single spaces.
pub(crate) fn collapse_whitespace(raw: &str) -> String {
    let mut out = String::new();
    for part in raw.split_whitespace() {
        if !out.is_empty() {
            out.push(' ');
        }
        out.push_str(part);
    }
    out
}

/// Strip HTML comments (`<!-- ... -->`) and raw `<script>` / `<style>` blocks.
pub(crate) fn strip_ignored_blocks(html: &str) -> String {
    let mut out = String::with_capacity(html.len());
    let mut i = 0;
    while let Some(tail) = html.get(i..) {
        if tail.is_empty() {
            break;
        }
        if let Some(after_open) = tail.strip_prefix("<!--") {
            if let Some(end) = after_open.find("-->") {
                i += 4 + end + 3;
                continue;
            }
            break;
        }
        if let Some(skip_to) = skip_raw_tag(tail, "script").or_else(|| skip_raw_tag(tail, "style"))
        {
            i += skip_to;
            continue;
        }
        let Some(ch) = tail.chars().next() else {
            break;
        };
        out.push(ch);
        i += ch.len_utf8();
    }
    out
}

fn skip_raw_tag(slice: &str, tag: &str) -> Option<usize> {
    let bytes = slice.as_bytes();
    if bytes.first().copied() != Some(b'<') {
        return None;
    }
    let rest = bytes.get(1..)?;
    let tag_bytes = tag.as_bytes();
    if rest.len() < tag_bytes.len() || !rest[..tag_bytes.len()].eq_ignore_ascii_case(tag_bytes) {
        return None;
    }
    let after = rest.get(tag_bytes.len()).copied()?;
    if !matches!(after, b'>' | b' ' | b'\t' | b'\r' | b'\n' | b'/') {
        return None;
    }
    let close_len = 2 + tag_bytes.len();
    let mut search_from = 1 + tag_bytes.len();
    while search_from + close_len <= bytes.len() {
        if bytes[search_from] == b'<'
            && bytes[search_from + 1] == b'/'
            && bytes[search_from + 2..search_from + close_len].eq_ignore_ascii_case(tag_bytes)
        {
            let after_close = bytes.get(search_from + close_len).copied();
            if matches!(
                after_close,
                Some(b'>' | b' ' | b'\t' | b'\r' | b'\n' | b'/')
            ) && let Some(gt_rel) = bytes[search_from + close_len..]
                .iter()
                .position(|&b| b == b'>')
            {
                return Some(search_from + close_len + gt_rel + 1);
            }
        }
        search_from += 1;
    }
    Some(bytes.len())
}

#[derive(Debug, Clone)]
pub(crate) struct ParsedCell {
    pub is_th: bool,
    pub col_seq: Option<String>,
    pub text: String,
    pub buttons: Vec<String>,
    pub nested_tables: Vec<ParsedTable>,
}

#[derive(Debug, Clone)]
pub(crate) struct ParsedRow {
    pub in_thead: bool,
    pub cells: Vec<ParsedCell>,
}

#[derive(Debug, Clone)]
pub(crate) struct ParsedTable {
    pub rows: Vec<ParsedRow>,
}

struct TableBuilder {
    in_thead: bool,
    rows: Vec<ParsedRow>,
    current_row: Option<ParsedRow>,
    current_cell: Option<ParsedCell>,
    current_button: Option<String>,
}

impl TableBuilder {
    fn new() -> Self {
        Self {
            in_thead: false,
            rows: Vec::new(),
            current_row: None,
            current_cell: None,
            current_button: None,
        }
    }

    fn finish_button(&mut self) {
        if let Some(btn_raw) = self.current_button.take() {
            let normalized = collapse_whitespace(&decode_entities(&btn_raw));
            if !normalized.is_empty()
                && let Some(cell) = self.current_cell.as_mut()
            {
                cell.buttons.push(normalized);
            }
        }
    }

    fn finish_cell(&mut self) {
        self.finish_button();
        if let Some(mut cell) = self.current_cell.take() {
            cell.text = collapse_whitespace(&decode_entities(&cell.text));
            if let Some(row) = self.current_row.as_mut() {
                row.cells.push(cell);
            }
        }
    }

    fn finish_row(&mut self) {
        self.finish_cell();
        if let Some(row) = self.current_row.take()
            && !row.cells.is_empty()
        {
            self.rows.push(row);
        }
    }

    fn finish(mut self) -> ParsedTable {
        self.finish_row();
        ParsedTable { rows: self.rows }
    }
}

fn starts_like_html_tag(tag_slice: &str) -> bool {
    let bytes = tag_slice.as_bytes();
    if bytes.first().copied() != Some(b'<') {
        return false;
    }
    match bytes.get(1).copied() {
        Some(b'a'..=b'z' | b'A'..=b'Z' | b'!' | b'?') => true,
        Some(b'/') => matches!(bytes.get(2).copied(), Some(b'a'..=b'z' | b'A'..=b'Z')),
        _ => false,
    }
}

pub(crate) fn parse_tables(html: &str) -> Vec<ParsedTable> {
    let mut root_tables = Vec::new();
    let mut stack: Vec<TableBuilder> = Vec::new();
    let mut pos = 0;

    while let Some(rem) = html.get(pos..) {
        if rem.is_empty() {
            break;
        }
        let Some(lt_rel) = rem.find('<') else {
            if let Some(top) = stack.last_mut() {
                append_text(top, rem);
            }
            break;
        };
        if lt_rel > 0
            && let Some(text_part) = rem.get(..lt_rel)
            && let Some(top) = stack.last_mut()
        {
            append_text(top, text_part);
        }
        let tag_start = pos + lt_rel;
        let Some(tag_slice) = html.get(tag_start..) else {
            break;
        };
        if !starts_like_html_tag(tag_slice) {
            if let Some(top) = stack.last_mut() {
                append_text(top, "<");
            }
            pos = tag_start + 1;
            continue;
        }
        let Some(gt_rel) = find_tag_end(tag_slice) else {
            break;
        };
        let Some(raw_tag) = tag_slice.get(1..gt_rel) else {
            pos = tag_start + 1;
            continue;
        };
        pos = tag_start + gt_rel + 1;

        let trimmed = raw_tag.trim();
        let (is_close, body) = match trimmed.strip_prefix('/') {
            Some(rest) => (true, rest.trim_start()),
            None => (false, trimmed),
        };
        let name_end = body
            .find(|c: char| c.is_ascii_whitespace() || c == '/')
            .unwrap_or(body.len());
        let Some(name_slice) = body.get(..name_end) else {
            continue;
        };
        let tag_name = name_slice.to_ascii_lowercase();
        let attrs = body.get(name_end..).unwrap_or("");

        match (is_close, tag_name.as_str()) {
            (false, "table") => {
                if stack.len() < 16 {
                    stack.push(TableBuilder::new());
                }
            }
            (true, "table") => {
                if let Some(builder) = stack.pop() {
                    let finished = builder.finish();
                    if let Some(parent) = stack.last_mut() {
                        if let Some(cell) = parent.current_cell.as_mut() {
                            cell.nested_tables.push(finished);
                        }
                    } else {
                        root_tables.push(finished);
                    }
                }
            }
            (false, "thead") => {
                if let Some(top) = stack.last_mut() {
                    top.in_thead = true;
                }
            }
            (true, "thead") => {
                if let Some(top) = stack.last_mut() {
                    top.finish_row();
                    top.in_thead = false;
                }
            }
            (false, "tbody") | (true, "tbody") => {
                if let Some(top) = stack.last_mut() {
                    top.finish_row();
                }
            }
            (false, "tr") => {
                if let Some(top) = stack.last_mut() {
                    top.finish_row();
                    top.current_row = Some(ParsedRow {
                        in_thead: top.in_thead,
                        cells: Vec::new(),
                    });
                }
            }
            (true, "tr") => {
                if let Some(top) = stack.last_mut() {
                    top.finish_row();
                }
            }
            (false, "th" | "td") => {
                if let Some(top) = stack.last_mut() {
                    if top.current_row.is_none() {
                        top.current_row = Some(ParsedRow {
                            in_thead: top.in_thead,
                            cells: Vec::new(),
                        });
                    }
                    top.finish_cell();
                    top.current_cell = Some(ParsedCell {
                        is_th: tag_name == "th",
                        col_seq: extract_attr(attrs, "data-col-seq"),
                        text: String::new(),
                        buttons: Vec::new(),
                        nested_tables: Vec::new(),
                    });
                }
            }
            (true, "th" | "td") => {
                if let Some(top) = stack.last_mut() {
                    top.finish_cell();
                }
            }
            (false, "button") => {
                if let Some(top) = stack.last_mut()
                    && top.current_cell.is_some()
                {
                    top.finish_button();
                    top.current_button = Some(String::new());
                }
            }
            (true, "button") => {
                if let Some(top) = stack.last_mut() {
                    top.finish_button();
                }
            }
            _ => {}
        }
    }
    root_tables
}

pub(crate) fn collect_tables<'a>(table: &'a ParsedTable, out: &mut Vec<&'a ParsedTable>) {
    out.push(table);
    for row in &table.rows {
        for cell in &row.cells {
            for nested in &cell.nested_tables {
                collect_tables(nested, out);
            }
        }
    }
}

fn append_text(top: &mut TableBuilder, slice: &str) {
    if let Some(btn) = top.current_button.as_mut() {
        btn.push_str(slice);
    }
    if let Some(cell) = top.current_cell.as_mut() {
        cell.text.push_str(slice);
    }
}

fn find_tag_end(slice: &str) -> Option<usize> {
    let mut quote: Option<u8> = None;
    for (idx, b) in slice.bytes().enumerate().skip(1) {
        match (quote, b) {
            (Some(q), ch) if ch == q => quote = None,
            (None, b'"' | b'\'') => quote = Some(b),
            (None, b'>') => return Some(idx),
            _ => {}
        }
    }
    None
}

pub(crate) fn extract_attr(attrs: &str, target: &str) -> Option<String> {
    let bytes = attrs.as_bytes();
    let mut i = 0;
    while i < bytes.len() {
        while i < bytes.len() && bytes[i].is_ascii_whitespace() {
            i += 1;
        }
        if i >= bytes.len() || bytes[i] == b'/' {
            break;
        }
        let name_start = i;
        while i < bytes.len()
            && !bytes[i].is_ascii_whitespace()
            && bytes[i] != b'='
            && bytes[i] != b'/'
        {
            i += 1;
        }
        let Some(name) = attrs.get(name_start..i) else {
            break;
        };
        while i < bytes.len() && bytes[i].is_ascii_whitespace() {
            i += 1;
        }
        let val = if i < bytes.len() && bytes[i] == b'=' {
            i += 1;
            while i < bytes.len() && bytes[i].is_ascii_whitespace() {
                i += 1;
            }
            if i < bytes.len() && (bytes[i] == b'"' || bytes[i] == b'\'') {
                let q = bytes[i];
                i += 1;
                let v_start = i;
                while i < bytes.len() && bytes[i] != q {
                    i += 1;
                }
                let out = attrs.get(v_start..i);
                if i < bytes.len() {
                    i += 1;
                }
                out
            } else {
                let v_start = i;
                while i < bytes.len() && !bytes[i].is_ascii_whitespace() {
                    i += 1;
                }
                attrs.get(v_start..i)
            }
        } else {
            None
        };
        if name.eq_ignore_ascii_case(target) {
            return val.map(|v| decode_entities(v).trim().to_owned());
        }
    }
    None
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn decode_entities_is_single_pass_and_never_double_unescapes_amp() {
        assert_eq!(decode_entities("&amp;lt;script&amp;gt;"), "&lt;script&gt;");
        assert_eq!(decode_entities("&amp;amp;&amp;nbsp;"), "&amp;&nbsp;");
        assert_eq!(
            decode_entities("A&nbsp;B&#160;C &lt;1&gt; &quot;q&quot; &#39;s&#39; &apos;t&apos;"),
            "A B C <1> \"q\" 's' 't'"
        );
        assert_eq!(decode_entities("&unknown; &"), "&unknown; &");
    }
}
