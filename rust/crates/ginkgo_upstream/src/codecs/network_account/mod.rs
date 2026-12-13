//! API.md §6I portal personal metrics (`it.buaa.edu.cn`) & campus network traffic
//! HTML table decoder (`zfw.buaa.edu.cn/home`). Pure Rust, zero external HTML deps.
mod portal;
mod quantity;
mod traffic;

pub use portal::{
    parse_net_fee_minor, parse_non_negative_count, parse_portal_detail, parse_portal_info,
    parse_portal_items, KEY_BOOK_NUM, KEY_CLOUD_DRIVE, KEY_MAIL_UNREAD, KEY_NET_FEE,
    TARGET_PORTAL_KEYS,
};
pub use traffic::parse_traffic_html;

#[cfg(test)]
mod tests {
    use super::*;
    use crate::ErrorCode;
    use serde_json::json;

    #[test]
    fn parses_portal_items_and_details_with_isolated_faults() {
        let items = json!({
            "e": 0,
            "m": "ok",
            "d": {
                "data": [
                    {"key": "net.netFee", "id": 101},
                    {"key": "book.bookNum", "id": "202"},
                    {"key": "mail.unread", "id": "303"},
                    {"key": "mail.unread", "id": "999"},
                    {"key": "wangPan.wangPan", "id": "404"}
                ]
            }
        });
        let map = parse_portal_items(&items).expect("envelope ok");
        assert_eq!(map[KEY_NET_FEE].as_deref().ok(), Some("101"));
        assert_eq!(map[KEY_BOOK_NUM].as_deref().ok(), Some("202"));
        assert!(
            map[KEY_MAIL_UNREAD].is_err(),
            "duplicate key must fail only that metric"
        );
        assert_eq!(map[KEY_CLOUD_DRIVE].as_deref().ok(), Some("404"));

        let fee =
            parse_portal_detail(&json!({"e": 0, "d": {"data": {"value": "36.50", "unit": "元"}}}))
                .expect("netFee detail");
        assert_eq!(parse_net_fee_minor(&fee).expect("minor"), 3650);

        let login_err = parse_portal_items(&json!({"e": 10013, "m": "not login"})).unwrap_err();
        assert_eq!(login_err.detail.as_deref(), Some("portal_login_required"));
    }

    #[test]
    fn parses_reordered_traffic_columns_and_isolates_nested_package_validity_column() {
        let html = r#"
        <html><body>
          <table class="summary-other"><thead><tr><th data-col-seq="1">无关表</th></tr></thead></table>
          <table class="kv-grid-table">
            <thead>
              <tr>
                <th data-col-seq="2">计费流量剩余(不含套餐)</th>
                <th data-col-seq="0">产品名称</th>
                <th data-col-seq="5">已用流量</th>
                <th data-col-seq="9">免费流量剩余(不含套餐)</th>
                <th data-col-seq="13">套餐详情</th>
              </tr>
            </thead>
            <tbody>
              <tr>
                <td data-col-seq="2">0M</td>
                <td data-col-seq="0">学生校园网</td>
                <td data-col-seq="5">18.25G</td>
                <td data-col-seq="9">10.5G</td>
                <td data-col-seq="13">
                  <table class="nested-pkg">
                    <thead>
                      <tr>
                        <th data-col-seq="1">套餐名称</th>
                        <th data-col-seq="2">统计</th>
                        <th data-col-seq="3">有效期</th>
                      </tr>
                    </thead>
                    <tbody>
                      <tr>
                        <td data-col-seq="1">学期赠送包</td>
                        <td data-col-seq="2">
                          <button type="button">总流量：20G</button>
                          <button type="button">可用流量：512M</button>
                        </td>
                        <td data-col-seq="3">0天</td>
                      </tr>
                    </tbody>
                  </table>
                </td>
              </tr>
              <tr>
                <td data-col-seq="2">5.00G</td>
                <td data-col-seq="0">家属区宽带</td>
                <td data-col-seq="5">120M</td>
                <td data-col-seq="9">20.00G</td>
                <td data-col-seq="13">--</td>
              </tr>
            </tbody>
          </table>
        </body></html>
        "#;

        let products = parse_traffic_html(html).expect("valid traffic html");
        assert_eq!(products.len(), 2);
        assert_eq!(products[0].product_name.as_deref(), Some("学生校园网"));
        assert_eq!(products[0].used_text, "18.25G");
        assert_eq!(products[0].free_remaining_text, "11G");
        assert_eq!(products[0].paid_remaining_text, "0M");
        assert_eq!(products[0].package_count, 1);

        // Without nested packages, original string & decimals stay untouched.
        assert_eq!(products[1].product_name.as_deref(), Some("家属区宽带"));
        assert_eq!(products[1].free_remaining_text, "20.00G");
        assert_eq!(products[1].paid_remaining_text, "5.00G");
        assert_eq!(products[1].package_count, 0);
    }

    #[test]
    fn rejects_missing_headers_or_malformed_traffic_values() {
        assert_eq!(
            parse_traffic_html("<html><body><form id='login'></form></body></html>")
                .unwrap_err()
                .code,
            ErrorCode::ChangedResponse
        );
        let bad_cell = r#"
        <table>
          <thead><tr>
            <th data-col-seq="1">已用流量</th>
            <th data-col-seq="2">免费流量剩余(不含套餐)</th>
            <th data-col-seq="3">计费流量剩余(不含套餐)</th>
          </tr></thead>
          <tbody><tr>
            <td data-col-seq="1">0天</td>
            <td data-col-seq="2">10G</td>
            <td data-col-seq="3">0G</td>
          </tr></tbody>
        </table>
        "#;
        assert_eq!(
            parse_traffic_html(bad_cell).unwrap_err().code,
            ErrorCode::ChangedResponse
        );
    }

    #[test]
    fn handles_utf8_after_angle_brackets_and_unitless_zero_without_panicking() {
        let html = r#"
        <html><body>
          <div>提示：<免费套餐说明> 与 <a title="<中文属性>">说明</a></div>
          <script>if (1 < 2) { var t = "<中文脚本>"; }</script>
          <table>
            <thead><tr>
              <th data-col-seq="0">产品名称</th>
              <th data-col-seq="1">已用流量</th>
              <th data-col-seq="2">免费流量剩余（不含套餐）</th>
              <th data-col-seq="3">计费流量剩余（不含套餐）</th>
            </tr></thead>
            <tbody><tr>
              <td data-col-seq="0">校园网<研究生></td>
              <td data-col-seq="1">12.5G</td>
              <td data-col-seq="2">17.5G</td>
              <td data-col-seq="3">0</td>
            </tr></tbody>
          </table>
        </body></html>
        "#;
        let products = parse_traffic_html(html).expect("utf-8 angle bracket html");
        assert_eq!(products.len(), 1);
        assert_eq!(products[0].product_name.as_deref(), Some("校园网<研究生>"));
        assert_eq!(products[0].used_text, "12.5G");
        assert_eq!(products[0].free_remaining_text, "17.5G");
        assert_eq!(products[0].paid_remaining_text, "0");
    }

    #[test]
    fn traffic_cells_do_not_double_unescape_amp_entities() {
        let html = r#"
        <table>
          <thead><tr>
            <th data-col-seq="0">产品名称</th>
            <th data-col-seq="1">已用流量</th>
            <th data-col-seq="2">免费流量剩余(不含套餐)</th>
            <th data-col-seq="3">计费流量剩余(不含套餐)</th>
          </tr></thead>
          <tbody><tr>
            <td data-col-seq="0">A&amp;lt;B&amp;gt;</td>
            <td data-col-seq="1">1G</td>
            <td data-col-seq="2">2G</td>
            <td data-col-seq="3">0G</td>
          </tr></tbody>
        </table>
        "#;
        let products = parse_traffic_html(html).expect("valid traffic html");
        assert_eq!(products[0].product_name.as_deref(), Some("A&lt;B&gt;"));
    }
}
