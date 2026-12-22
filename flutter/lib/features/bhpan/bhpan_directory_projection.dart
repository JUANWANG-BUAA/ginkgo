import 'package:ginkgo_mirror/application/bhpan.dart';

/// One projection per live directory snapshot. Weak keys allow old directory
/// and share results to be collected as soon as their owner drops them.
class BhpanDirectoryProjection {
  final _snapshots = Expando<_SortedDirectory>();

  List<BhpanItem> items(
    BhpanDirListing? source,
    BhpanSortField field,
    bool ascending, [
    String filter = '',
  ]) {
    if (source == null || source.items.isEmpty) return const [];
    var ordered = _snapshots[source];
    if (ordered == null ||
        ordered.field != field ||
        ordered.ascending != ascending) {
      ordered = _SortedDirectory(
        field,
        ascending,
        sortBhpanItems(source.items, field: field, ascending: ascending),
      );
      _snapshots[source] = ordered;
    }
    return ordered.matching(filter);
  }
}

class _SortedDirectory {
  _SortedDirectory(this.field, this.ascending, this.items);
  final BhpanSortField field;
  final bool ascending;
  final List<BhpanItem> items;
  String _needle = '';
  List<BhpanItem> _matches = const [];

  List<BhpanItem> matching(String filter) {
    final needle = filter.trim().toLowerCase();
    if (_needle != needle) {
      _needle = needle;
      _matches = needle.isEmpty
          ? const []
          : List.unmodifiable(filterBhpanItems(items, needle));
    }
    return needle.isEmpty ? items : _matches;
  }
}
