import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/pub_api_service.dart';
import '../domain/package_models.dart';

abstract class PackageRepository {
  Future<SearchResultPage> searchPackages(SearchFilter filter, {int page = 1});

  Future<List<String>> getPublisherPackageNames(String publisherId);

  Future<List<PackageSummary>> enrichPackages(
    List<String> names, {
    bool forceRefresh = false,
  });

  Future<PackageDetail> getPackageDetail(
    String name, {
    bool forceRefresh = false,
  });

  Future<PackageDocs> getPackageDocs({
    required String name,
    required String version,
    required String archiveUrl,
    String? repositoryUrl,
  });
}

final packageRepositoryProvider = Provider<PackageRepository>((ref) {
  return PubPackageRepository(ref.watch(pubApiServiceProvider));
});

class _CacheEntry<T> {
  _CacheEntry(this.value, this.storedAt);

  final T value;
  final DateTime storedAt;

  bool isExpired(Duration ttl) => DateTime.now().difference(storedAt) > ttl;
}

class PubPackageRepository implements PackageRepository {
  PubPackageRepository(this._api);

  final PubApiService _api;

  static const Duration _cacheTtl = Duration(minutes: 10);
  static const int _enrichBatchSize = 5;
  static const int _maxPublisherPages = 20;

  final Map<String, _CacheEntry<PackageDetail>> _detailCache = {};
  final Map<String, _CacheEntry<PackageDocs>> _docsCache = {};

  @override
  Future<SearchResultPage> searchPackages(
    SearchFilter filter, {
    int page = 1,
  }) async {
    final query = filter.buildQueryString();
    final apiSort = switch (filter.sort) {
      SearchSort.relevance => null,
      SearchSort.updated => 'updated',
      SearchSort.likes => 'like',
      SearchSort.points => 'points',
      SearchSort.downloads => 'downloads',
    };

    final json = await _api.searchPackages(
      query: query,
      page: page,
      sort: apiSort,
    );

    final rawPackages = json['packages'];
    final names = <String>[];
    if (rawPackages is List) {
      for (final item in rawPackages) {
        if (item is Map && item['package'] is String) {
          names.add(item['package'] as String);
        }
      }
    }

    final hasNext = json['next'] != null;
    final summaries = await enrichPackages(names);

    final sorted = _applyLocalSort(summaries, filter.sort);

    return SearchResultPage(
      packages: sorted,
      hasNext: hasNext,
      nextPage: page + 1,
    );
  }

  List<PackageSummary> _applyLocalSort(
    List<PackageSummary> list,
    SearchSort sort,
  ) {
    final copy = [...list];
    switch (sort) {
      case SearchSort.likes:
        copy.sort((a, b) => b.score.likeCount.compareTo(a.score.likeCount));
        return copy;
      case SearchSort.points:
        copy.sort(
          (a, b) => (b.score.grantedPoints ?? -1).compareTo(
            a.score.grantedPoints ?? -1,
          ),
        );
        return copy;
      case SearchSort.downloads:
        copy.sort(
          (a, b) => (b.score.downloadCount30Days ?? -1).compareTo(
            a.score.downloadCount30Days ?? -1,
          ),
        );
        return copy;
      case SearchSort.updated:
        copy.sort((a, b) {
          final ad = a.published ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bd = b.published ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bd.compareTo(ad);
        });
        return copy;
      case SearchSort.relevance:
        return copy;
    }
  }

  @override
  Future<List<String>> getPublisherPackageNames(String publisherId) async {
    final normalized = publisherId.trim().toLowerCase();
    if (normalized.isEmpty) return const [];

    final collected = <String>{};
    var page = 1;
    while (page <= _maxPublisherPages) {
      final json = await _api.searchPackages(
        query: 'publisher:$normalized',
        page: page,
      );

      final rawPackages = json['packages'];
      if (rawPackages is List) {
        for (final item in rawPackages) {
          if (item is Map && item['package'] is String) {
            collected.add(item['package'] as String);
          }
        }
      }

      if (json['next'] == null) break;
      page++;
    }

    return collected.toList()..sort();
  }

  @override
  Future<List<PackageSummary>> enrichPackages(
    List<String> names, {
    bool forceRefresh = false,
  }) async {
    final results = <PackageSummary>[];
    for (var i = 0; i < names.length; i += _enrichBatchSize) {
      final end = (i + _enrichBatchSize < names.length)
          ? i + _enrichBatchSize
          : names.length;
      final batch = names.sublist(i, end);
      final batchResults = await Future.wait(
        batch.map((name) async {
          try {
            final detail = await getPackageDetail(
              name,
              forceRefresh: forceRefresh,
            );
            return PackageSummary.fromDetail(detail);
          } catch (_) {
            return null;
          }
        }),
      );
      results.addAll(batchResults.whereType<PackageSummary>());
    }
    return results;
  }

  @override
  Future<PackageDetail> getPackageDetail(
    String name, {
    bool forceRefresh = false,
  }) async {
    final cached = _detailCache[name];
    if (!forceRefresh && cached != null && !cached.isExpired(_cacheTtl)) {
      return cached.value;
    }

    final results = await Future.wait([
      _api.getPackageInfo(name),
      _api.getPackageScore(name).catchError((_) => <String, dynamic>{}),
      _api.getPackagePublisher(name),
    ]);

    final info = PackageInfo.fromJson(results[0] as Map<String, dynamic>);
    final score = PackageScore.fromJson(results[1] as Map<String, dynamic>);
    final publisherId = results[2] as String?;

    final detail = PackageDetail(
      info: info,
      score: score,
      publisherId: publisherId,
    );
    _detailCache[name] = _CacheEntry(detail, DateTime.now());
    return detail;
  }

  @override
  Future<PackageDocs> getPackageDocs({
    required String name,
    required String version,
    required String archiveUrl,
    String? repositoryUrl,
  }) async {
    final key = '$name@$version';
    final cached = _docsCache[key];
    if (cached != null && !cached.isExpired(_cacheTtl)) {
      return cached.value;
    }

    final result = await _api.fetchPackageDocs(
      archiveUrl: archiveUrl,
      repositoryUrl: repositoryUrl,
    );
    final docs = PackageDocs(
      readme: result.readme,
      changelog: result.changelog,
    );
    _docsCache[key] = _CacheEntry(docs, DateTime.now());
    return docs;
  }
}
