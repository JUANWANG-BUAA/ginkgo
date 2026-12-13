import 'package:flutter/cupertino.dart';
import 'package:ginkgo_mirror/application/mirror_service.dart';
import 'package:ginkgo_mirror/shared/homework_feed.dart';

/// Reset retained pages only after Rust has finished clearing its snapshots.
/// A new subtree also discards offstage tab routes and outstanding UI responses.
class QueryCacheScope extends StatefulWidget {
  const QueryCacheScope({super.key, required this.child});
  final Widget child;

  /// Share reads only within the current account subtree and gateway instance.
  static HomeworkFeed homework(
    BuildContext context,
    AcademicGateway service,
    VoidCallback listener,
  ) {
    final scope = context.findAncestorStateOfType<_QueryCacheScopeState>();
    final feeds = scope?._homework;
    final feed =
        feeds?.putIfAbsent(
          service,
          () => HomeworkFeed(
            service,
            onUnused: (old) {
              if (identical(feeds[service], old)) feeds.remove(service);
            },
          ),
        ) ??
        HomeworkFeed(service);
    feed.addListener(listener);
    return feed;
  }

  static void invalidate(BuildContext context) =>
      context.findAncestorStateOfType<_QueryCacheScopeState>()?.invalidate();

  @override
  State<QueryCacheScope> createState() => _QueryCacheScopeState();
}

class _QueryCacheScopeState extends State<QueryCacheScope> {
  final _homework = Map<AcademicGateway, HomeworkFeed>.identity();
  int generation = 0;
  void invalidate() {
    _homework.clear();
    setState(() => generation++);
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: ValueKey(generation), child: widget.child);
}
