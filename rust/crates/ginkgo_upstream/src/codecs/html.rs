//! Shared HTML entity decoding, tag stripping, ignored-block removal, and
//! lightweight nested HTML table parsing (pure Rust, zero external HTML deps).
use regex::Regex;
use std::sync::LazyLock;

static TAG_RE: LazyLock<Regex> = LazyLock::new(|| Regex::new(r"(?s)<[^>]*>").expect("tag regex"));

fn decode_named_entity(name: &str) -> Option<&'static str> {
    match name {
        "nbsp" | "ensp" | "thinsp" => Some(" "),
        "emsp" => Some("\u{3000}"),
        "shy" => Some(""),
        "amp" | "AMP" => Some("&"),
        "lt" | "LT" => Some("<"),
        "gt" | "GT" => Some(">"),
        "quot" | "QUOT" => Some("\""),
        "apos" => Some("'"),
        "times" => Some("×"),
        "divide" => Some("÷"),
        "plusmn" => Some("±"),
        "minus" => Some("−"),
        "middot" => Some("·"),
        "bull" => Some("•"),
        "le" => Some("≤"),
        "ge" => Some("≥"),
        "ne" => Some("≠"),
        "asymp" => Some("≈"),
        "equiv" => Some("≡"),
        "infin" => Some("∞"),
        "deg" => Some("°"),
        "prime" => Some("′"),
        "Prime" => Some("″"),
        "permil" => Some("‰"),
        "larr" => Some("←"),
        "rarr" => Some("→"),
        "uarr" => Some("↑"),
        "darr" => Some("↓"),
        "harr" => Some("↔"),
        "lsquo" => Some("‘"),
        "rsquo" => Some("’"),
        "ldquo" => Some("“"),
        "rdquo" => Some("”"),
        "sbquo" => Some("‚"),
        "bdquo" => Some("„"),
        "ndash" => Some("–"),
        "mdash" => Some("—"),
        "hellip" => Some("…"),
        "copy" => Some("©"),
        "reg" => Some("®"),
        "trade" => Some("™"),
        "sect" => Some("§"),
        "alpha" => Some("α"),
        "beta" => Some("β"),
        "gamma" => Some("γ"),
        "delta" => Some("δ"),
        "Delta" => Some("Δ"),
        "epsilon" => Some("ε"),
        "theta" => Some("θ"),
        "lambda" => Some("λ"),
        "mu" => Some("μ"),
        "pi" => Some("π"),
        "rho" => Some("ρ"),
        "sigma" => Some("σ"),
        "Sigma" => Some("Σ"),
        "tau" => Some("τ"),
        "phi" => Some("φ"),
        "omega" => Some("ω"),
        "Omega" => Some("Ω"),
        "NBSP" => Some(" "),
        _ => None,
    }
}

fn decode_numeric_entity(body: &str) -> Option<char> {
    let digits = body.strip_prefix('#')?;
    let code = if let Some(hex) = digits
        .strip_prefix('x')
        .or_else(|| digits.strip_prefix('X'))
    {
        if hex.is_empty() || hex.len() > 6 || !hex.bytes().all(|b| b.is_ascii_hexdigit()) {
            return None;
        }
        u32::from_str_radix(hex, 16).ok()?
    } else {
        if digits.is_empty() || digits.len() > 7 || !digits.bytes().all(|b| b.is_ascii_digit()) {
            return None;
        }
        digits.parse::<u32>().ok()?
    };
    if code == 0xA0 {
        return Some(' ');
    }
    if code == 0xAD || code < 0x20 && code != 0x09 && code != 0x0A {
        return None;
    }
    if (0x7F..=0x9F).contains(&code) {
        return None;
    }
    char::from_u32(code)
}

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
        let mut consumed = None;
        let bytes = rest.as_bytes();
        let search_limit = bytes.len().min(16);
        if let Some(semi) = bytes[1..search_limit].iter().position(|&b| b == b';') {
            let body = &rest[1..1 + semi];
            let valid_span = !body.is_empty()
                && !body
                    .bytes()
                    .any(|b| b.is_ascii_whitespace() || b == b'&' || b == b'<');
            if valid_span {
                if body == "#173" || body.eq_ignore_ascii_case("#xad") {
                    consumed = Some(&rest[1 + semi + 1..]);
                } else if let Some(ch) = decode_numeric_entity(body) {
                    out.push(ch);
                    consumed = Some(&rest[1 + semi + 1..]);
                } else if let Some(s) = decode_named_entity(body) {
                    out.push_str(s);
                    consumed = Some(&rest[1 + semi + 1..]);
                }
            }
        }
        match consumed {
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

#[derive(Debug, Clone, Copy)]
enum HtmlListKind {
    Unordered,
    Ordered(usize),
}

fn is_readable_block_tag(name: &str) -> bool {
    matches!(
        name,
        "p" | "div"
            | "br"
            | "li"
            | "ul"
            | "ol"
            | "tr"
            | "td"
            | "th"
            | "table"
            | "h1"
            | "h2"
            | "h3"
            | "h4"
            | "h5"
            | "h6"
            | "blockquote"
            | "pre"
            | "hr"
            | "section"
            | "article"
            | "header"
            | "footer"
            | "main"
            | "aside"
            | "figure"
            | "figcaption"
            | "dl"
            | "dt"
            | "dd"
    )
}

fn contains_block_html_tag(html: &str) -> bool {
    let mut pos = 0;
    while let Some(rem) = html.get(pos..) {
        let Some(lt_rel) = rem.find('<') else {
            break;
        };
        let tag_start = pos + lt_rel;
        let Some(tag_slice) = html.get(tag_start..) else {
            break;
        };
        if !starts_like_html_tag(tag_slice) {
            pos = tag_start + 1;
            continue;
        }
        let Some(gt_rel) = find_tag_end(tag_slice) else {
            pos = tag_start + 1;
            continue;
        };
        pos = tag_start + gt_rel + 1;
        let Some(raw_tag) = tag_slice.get(1..gt_rel) else {
            continue;
        };
        let body = raw_tag.trim().trim_start_matches('/').trim_start();
        let name_end = body
            .find(|c: char| c.is_ascii_whitespace() || c == '/')
            .unwrap_or(body.len());
        if let Some(name) = body.get(..name_end)
            && is_readable_block_tag(&name.to_ascii_lowercase())
        {
            return true;
        }
    }
    false
}

fn starts_with_explicit_list_marker(text: &str) -> bool {
    let trimmed = text.trim_start();
    if trimmed.is_empty() {
        return false;
    }
    if let Some(first) = trimmed.chars().next() {
        if matches!(first, '•' | '·') {
            return true;
        }
        if matches!(first, '-' | '*') && trimmed.chars().nth(1).is_some_and(char::is_whitespace) {
            return true;
        }
        if let Some(after_open) = trimmed
            .strip_prefix('(')
            .or_else(|| trimmed.strip_prefix('（'))
        {
            let digits_len = after_open
                .bytes()
                .take_while(|b| b.is_ascii_digit())
                .count();
            if (1..=3).contains(&digits_len)
                && after_open
                    .get(digits_len..)
                    .is_some_and(|rest| rest.starts_with(')') || rest.starts_with('）'))
            {
                return true;
            }
        }
    }
    let digits_len = trimmed.bytes().take_while(|b| b.is_ascii_digit()).count();
    if digits_len == 0 || digits_len > 3 {
        return false;
    }
    let Some(after_digits) = trimmed.get(digits_len..) else {
        return false;
    };
    if let Some(after_dot) = after_digits.strip_prefix('.') {
        return !after_dot.bytes().next().is_some_and(|b| b.is_ascii_digit());
    }
    after_digits.starts_with('、')
        || after_digits.starts_with(')')
        || after_digits.starts_with('）')
}

fn push_line_break(buf: &mut String) {
    while buf.ends_with([' ', '\t']) {
        buf.pop();
    }
    if !buf.is_empty() && !buf.ends_with('\n') {
        buf.push('\n');
    }
}

fn push_paragraph_break(buf: &mut String) {
    while buf.ends_with([' ', '\t']) {
        buf.pop();
    }
    if buf.is_empty() {
        return;
    }
    if !buf.ends_with('\n') {
        buf.push_str("\n\n");
    } else if !buf.ends_with("\n\n") {
        buf.push('\n');
    }
}

fn append_readable_chunk(buf: &mut String, raw_slice: &str, collapse_html_newlines: bool) {
    let decoded = decode_entities(raw_slice);
    if !collapse_html_newlines {
        buf.push_str(&decoded);
        return;
    }
    let mut prev_space = buf.ends_with([' ', '\t', '\n']);
    for ch in decoded.chars() {
        if matches!(ch, '\r' | '\n' | '\t' | ' ') {
            if !prev_space {
                buf.push(' ');
                prev_space = true;
            }
        } else {
            buf.push(ch);
            prev_space = false;
        }
    }
}

fn finalize_readable_lines(raw: &str) -> Option<String> {
    let normalized = raw.replace("\r\n", "\n").replace('\r', "\n");
    let mut lines = Vec::new();
    let mut last_was_blank = true;
    for line in normalized.split('\n') {
        let trimmed = line.trim();
        if trimmed.is_empty() {
            if !last_was_blank {
                lines.push("");
                last_was_blank = true;
            }
        } else {
            lines.push(trimmed);
            last_was_blank = false;
        }
    }
    while lines.last().is_some_and(|line| line.is_empty()) {
        lines.pop();
    }
    if lines.is_empty() {
        None
    } else {
        Some(lines.join("\n"))
    }
}

struct ReadableHtmlWalker {
    out: String,
    lists: Vec<HtmlListKind>,
    pending_li: Option<(String, String)>,
    pre_depth: usize,
    in_tr: bool,
    cell_sep_pending: bool,
    collapse_html_newlines: bool,
}

impl ReadableHtmlWalker {
    fn new(capacity: usize, collapse_html_newlines: bool) -> Self {
        Self {
            out: String::with_capacity(capacity),
            lists: Vec::new(),
            pending_li: None,
            pre_depth: 0,
            in_tr: false,
            cell_sep_pending: false,
            collapse_html_newlines,
        }
    }

    fn flush_li(&mut self) {
        let Some((prefix, raw_body)) = self.pending_li.take() else {
            return;
        };
        if let Some(cleaned) = finalize_readable_lines(&raw_body) {
            push_line_break(&mut self.out);
            if starts_with_explicit_list_marker(&cleaned) {
                self.out.push_str(&cleaned);
            } else {
                self.out.push_str(&prefix);
                self.out.push_str(&cleaned);
            }
        }
    }

    fn push_text(&mut self, slice: &str) {
        if slice.is_empty() {
            return;
        }
        let collapse = self.collapse_html_newlines && self.pre_depth == 0;
        let has_visible = decode_entities(slice).chars().any(|c| !c.is_whitespace());
        if has_visible && self.cell_sep_pending {
            self.cell_sep_pending = false;
            let target = self
                .pending_li
                .as_mut()
                .map_or(&mut self.out, |(_, buf)| buf);
            if !target.is_empty() && !target.ends_with(['\n', ' ']) {
                target.push_str("  ");
            }
        }
        let target = self
            .pending_li
            .as_mut()
            .map_or(&mut self.out, |(_, buf)| buf);
        append_readable_chunk(target, slice, collapse);
    }

    fn handle_tag(&mut self, is_close: bool, tag_name: &str) {
        match (is_close, tag_name) {
            (_, "br") => {
                if let Some((_, buf)) = self.pending_li.as_mut() {
                    push_line_break(buf);
                } else {
                    push_line_break(&mut self.out);
                }
            }
            (false, "img") => {
                const PLACEHOLDER: &str = "[含图片或公式，请前往官网查看]";
                let target = self
                    .pending_li
                    .as_mut()
                    .map_or(&mut self.out, |(_, buf)| buf);
                if !target.trim_end().ends_with(PLACEHOLDER) {
                    push_line_break(target);
                    target.push_str(PLACEHOLDER);
                    push_line_break(target);
                }
            }
            (false, "pre") => {
                self.flush_li();
                self.pre_depth += 1;
                push_paragraph_break(&mut self.out);
            }
            (true, "pre") => {
                self.flush_li();
                self.pre_depth = self.pre_depth.saturating_sub(1);
                push_paragraph_break(&mut self.out);
            }
            (false, "ul") => {
                self.flush_li();
                push_paragraph_break(&mut self.out);
                self.lists.push(HtmlListKind::Unordered);
            }
            (false, "ol") => {
                self.flush_li();
                push_paragraph_break(&mut self.out);
                self.lists.push(HtmlListKind::Ordered(0));
            }
            (true, "ul" | "ol") => {
                self.flush_li();
                self.lists.pop();
                if self.lists.is_empty() {
                    push_paragraph_break(&mut self.out);
                } else {
                    push_line_break(&mut self.out);
                }
            }
            (false, "li") => {
                self.flush_li();
                let prefix = match self.lists.last_mut() {
                    Some(HtmlListKind::Ordered(n)) => {
                        *n += 1;
                        format!("{n}. ")
                    }
                    _ => "• ".to_owned(),
                };
                self.pending_li = Some((prefix, String::new()));
            }
            (true, "li") => {
                self.flush_li();
                push_line_break(&mut self.out);
            }
            (false, "tr") => {
                self.flush_li();
                push_line_break(&mut self.out);
                self.in_tr = true;
                self.cell_sep_pending = false;
            }
            (true, "tr") => {
                self.flush_li();
                push_line_break(&mut self.out);
                self.in_tr = false;
                self.cell_sep_pending = false;
            }
            (true, "td" | "th") => {
                if self.in_tr {
                    self.cell_sep_pending = true;
                }
            }
            (_, tag) if is_readable_block_tag(tag) => {
                if self.pending_li.is_some() {
                    if let Some((_, buf)) = self.pending_li.as_mut() {
                        push_line_break(buf);
                    }
                } else {
                    push_paragraph_break(&mut self.out);
                }
            }
            _ => {}
        }
    }

    fn finish(mut self) -> Option<String> {
        self.flush_li();
        finalize_readable_lines(&self.out)
    }
}

/// Converts upstream HTML/plain text into clean, readable multi-paragraph plain text.
///
/// Only block-level tags insert breaks; inline styling tags (`<span>`, `<strong>`,
/// `<font>`, `<a>`, etc.) stay inline so sentences are never shattered across lines.
pub(crate) fn html_to_readable_text(raw: &str) -> Option<String> {
    let cleaned = strip_ignored_blocks(raw);
    let collapse_html_newlines = contains_block_html_tag(&cleaned);
    let mut walker = ReadableHtmlWalker::new(cleaned.len(), collapse_html_newlines);
    let mut pos = 0;

    while let Some(rem) = cleaned.get(pos..) {
        if rem.is_empty() {
            break;
        }
        let Some(lt_rel) = rem.find('<') else {
            walker.push_text(rem);
            break;
        };
        if lt_rel > 0
            && let Some(text_part) = rem.get(..lt_rel)
        {
            walker.push_text(text_part);
        }
        let tag_start = pos + lt_rel;
        let Some(tag_slice) = cleaned.get(tag_start..) else {
            break;
        };
        if !starts_like_html_tag(tag_slice) {
            walker.push_text("<");
            pos = tag_start + 1;
            continue;
        }
        let Some(gt_rel) = find_tag_end(tag_slice) else {
            walker.push_text("<");
            pos = tag_start + 1;
            continue;
        };
        pos = tag_start + gt_rel + 1;
        let Some(raw_tag) = tag_slice.get(1..gt_rel) else {
            continue;
        };
        let trimmed = raw_tag.trim();
        let (is_close, body) = match trimmed.strip_prefix('/') {
            Some(rest) => (true, rest.trim_start()),
            None => (false, trimmed),
        };
        let name_end = body
            .find(|c: char| c.is_ascii_whitespace() || c == '/')
            .unwrap_or(body.len());
        if let Some(name) = body.get(..name_end) {
            walker.handle_tag(is_close, &name.to_ascii_lowercase());
        }
    }

    walker.finish()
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

    #[test]
    fn decode_entities_covers_math_punctuation_greek_and_numeric_refs() {
        assert_eq!(
            decode_entities("50m&times;50m &middot; 90&deg; &le; &pi; &mdash; &ldquo;hi&rdquo;"),
            "50m×50m · 90° ≤ π — “hi”"
        );
        assert_eq!(
            decode_entities("&#215; &#x00D7; &#x3A9; &#173; &#0; &bogus"),
            "× × Ω  &#0; &bogus"
        );
    }

    #[test]
    fn html_to_readable_text_preserves_inline_spans_and_formats_blocks() {
        let html = "<p>MATLAB<span>仿真：</span>构建<span>50m</span>&times;<span>50m</span>场景<span>。</span></p>\
                    <p><span style=\"color:#333\"><strong>1.</strong> 完成实验报告</span><br/>提交 PDF</p>";
        assert_eq!(
            html_to_readable_text(html).as_deref(),
            Some("MATLAB仿真：构建50m×50m场景。\n\n1. 完成实验报告\n提交 PDF")
        );
    }

    #[test]
    fn html_to_readable_text_handles_lists_scripts_non_tags_and_empty_markup() {
        let list_html = "<ol><li><strong>1.</strong> 按要求完成</li><li>附加仿真图</li></ol>\
                         <script>alert('bad')</script><p>条件：x < 5 且 y > 1</p>";
        assert_eq!(
            html_to_readable_text(list_html).as_deref(),
            Some("1. 按要求完成\n2. 附加仿真图\n\n条件：x < 5 且 y > 1")
        );
        assert_eq!(html_to_readable_text("<p>&nbsp;<br/></p>"), None);
        assert_eq!(
            html_to_readable_text("第一行\n\n第二行 &times; 2").as_deref(),
            Some("第一行\n\n第二行 × 2")
        );
        assert_eq!(
            html_to_readable_text(
                "<p>加入初始误差：</p><p><img src=\"eq1.png\"/><img src=\"eq2.png\"/></p><p>仿真实际轨迹。</p>"
            )
            .as_deref(),
            Some("加入初始误差：\n\n[含图片或公式，请前往官网查看]\n\n仿真实际轨迹。")
        );
    }
}
