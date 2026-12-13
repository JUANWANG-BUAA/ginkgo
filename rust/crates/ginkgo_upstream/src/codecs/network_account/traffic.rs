//! Campus network traffic HTML table projection (`zfw.buaa.edu.cn/home`).
use super::quantity::{parse_traffic_quantity, sum_and_format_quantities, TrafficQuantity};
use crate::{
    codecs::html::{collect_tables, parse_tables, strip_ignored_blocks, ParsedCell, ParsedTable},
    AppError,
};
use ginkgo_domain::features::network_account::NetworkTrafficProduct;
use std::collections::{BTreeMap, HashSet};

pub fn parse_traffic_html(html: &str) -> Result<Vec<NetworkTrafficProduct>, AppError> {
    let cleaned = strip_ignored_blocks(html);
    let root_tables = parse_tables(&cleaned);
    let mut all_tables = Vec::new();
    for table in &root_tables {
        collect_tables(table, &mut all_tables);
    }

    let mut matched_tables = Vec::new();
    for table in all_tables {
        let headers = direct_headers(table)?;
        if headers.contains_key("已用流量")
            && headers.contains_key("免费流量剩余(不含套餐)")
            && headers.contains_key("计费流量剩余(不含套餐)")
        {
            matched_tables.push((table, headers));
        }
    }
    if matched_tables.len() != 1 {
        return Err(AppError::changed());
    }
    let (traffic_table, headers) = &matched_tables[0];
    let used_seq = &headers["已用流量"];
    let free_seq = &headers["免费流量剩余(不含套餐)"];
    let paid_seq = &headers["计费流量剩余(不含套餐)"];
    let name_seq = headers
        .get("产品名称")
        .or_else(|| headers.get("产品"))
        .or_else(|| headers.get("套餐/产品"));

    let mut products = Vec::new();
    for row in &traffic_table.rows {
        if row.in_thead || row.cells.iter().all(|c| c.is_th) {
            continue;
        }
        if !row.cells.iter().any(|c| !c.is_th && c.col_seq.is_some()) {
            continue;
        }

        let used_cell = find_unique_td(&row.cells, used_seq)?;
        let free_cell = find_unique_td(&row.cells, free_seq)?;
        let paid_cell = find_unique_td(&row.cells, paid_seq)?;

        let _used_qty = parse_traffic_quantity(&used_cell.text)?;
        let base_free_qty = parse_traffic_quantity(&free_cell.text)?;
        let _paid_qty = parse_traffic_quantity(&paid_cell.text)?;

        let product_name = name_seq
            .and_then(|seq| find_unique_td(&row.cells, seq).ok())
            .map(|c| c.text.trim().to_owned())
            .filter(|s| !s.is_empty());

        let mut pkg_quantities = Vec::new();
        for cell in &row.cells {
            for nested in &cell.nested_tables {
                extract_package_available_quantities(nested, &mut pkg_quantities)?;
            }
        }

        let package_count = u32::try_from(pkg_quantities.len()).map_err(|_| AppError::changed())?;
        let free_remaining_text = if pkg_quantities.is_empty() {
            free_cell.text.trim().to_owned()
        } else {
            let mut all = Vec::with_capacity(1 + pkg_quantities.len());
            all.push(base_free_qty);
            all.extend(pkg_quantities);
            sum_and_format_quantities(&all)?
        };

        products.push(NetworkTrafficProduct {
            product_name,
            used_text: used_cell.text.trim().to_owned(),
            free_remaining_text,
            paid_remaining_text: paid_cell.text.trim().to_owned(),
            package_count,
        });
    }

    Ok(products)
}

fn normalize_label(raw: &str) -> String {
    raw.split_whitespace()
        .collect::<String>()
        .replace('（', "(")
        .replace('）', ")")
}

fn direct_headers(table: &ParsedTable) -> Result<BTreeMap<String, String>, AppError> {
    let mut map = BTreeMap::new();
    let mut seen_seqs = HashSet::new();
    for row in &table.rows {
        for cell in &row.cells {
            if !cell.is_th {
                continue;
            }
            if let Some(seq) = &cell.col_seq {
                let normalized = normalize_label(&cell.text);
                let label = normalized.as_str();
                if label.is_empty() {
                    continue;
                }
                if matches!(
                    label,
                    "已用流量"
                        | "免费流量剩余(不含套餐)"
                        | "计费流量剩余(不含套餐)"
                        | "套餐名称"
                        | "统计"
                ) && (map.contains_key(label) || !seen_seqs.insert(seq.clone()))
                {
                    return Err(AppError::changed());
                }
                map.entry(normalized).or_insert_with(|| seq.clone());
            }
        }
    }
    Ok(map)
}

fn find_unique_td<'a>(cells: &'a [ParsedCell], col_seq: &str) -> Result<&'a ParsedCell, AppError> {
    let matches: Vec<&ParsedCell> = cells
        .iter()
        .filter(|c| !c.is_th && c.col_seq.as_deref() == Some(col_seq))
        .collect();
    if matches.len() != 1 {
        return Err(AppError::changed());
    }
    Ok(matches[0])
}

fn extract_package_available_quantities(
    table: &ParsedTable,
    out: &mut Vec<TrafficQuantity>,
) -> Result<(), AppError> {
    let headers = direct_headers(table)?;
    if headers.contains_key("套餐名称") && headers.contains_key("统计") {
        let stat_seq = &headers["统计"];
        for row in &table.rows {
            if row.in_thead || row.cells.iter().all(|c| c.is_th) {
                continue;
            }
            if !row.cells.iter().any(|c| !c.is_th && c.col_seq.is_some()) {
                continue;
            }
            let stat_cell = find_unique_td(&row.cells, stat_seq)?;
            for btn in &stat_cell.buttons {
                let compact = normalize_label(btn);
                if let Some(rest) = compact
                    .strip_prefix("可用流量：")
                    .or_else(|| compact.strip_prefix("可用流量:"))
                {
                    out.push(parse_traffic_quantity(rest)?);
                }
            }
        }
    }
    for row in &table.rows {
        for cell in &row.cells {
            for nested in &cell.nested_tables {
                extract_package_available_quantities(nested, out)?;
            }
        }
    }
    Ok(())
}
