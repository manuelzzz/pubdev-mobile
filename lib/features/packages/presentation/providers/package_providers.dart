import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/package_repository.dart';
import '../../domain/package_models.dart';

@immutable
class HomeSectionsData {
  const HomeSectionsData({
    required this.flutterFavorites,
    required this.popularFlutter,
    required this.popularDart,
    required this.recentlyUpdated,
  });

  final List<PackageSummary> flutterFavorites;
  final List<PackageSummary> popularFlutter;
  final List<PackageSummary> popularDart;
  final List<PackageSummary> recentlyUpdated;
}

final homeSectionsProvider = FutureProvider<HomeSectionsData>((ref) async {
  final repo = ref.watch(packageRepositoryProvider);

  final results = await Future.wait([
    repo.searchPackages(
      const SearchFilter(flutterFavoriteOnly: true),
      page: 1,
    ),
    repo.searchPackages(
      const SearchFilter(sdk: 'flutter', sort: SearchSort.relevance),
      page: 1,
    ),
    repo.searchPackages(
      const SearchFilter(sdk: 'dart', sort: SearchSort.relevance),
      page: 1,
    ),
    repo.searchPackages(
      const SearchFilter(sort: SearchSort.updated),
      page: 1,
    ),
  ]);

  return HomeSectionsData(
    flutterFavorites: results[0].packages.take(6).toList(growable: false),
    popularFlutter: results[1].packages.take(6).toList(growable: false),
    popularDart: results[2].packages.take(6).toList(growable: false),
    recentlyUpdated: results[3].packages.take(6).toList(growable: false),
  );
});

final searchFilterProvider =
    NotifierProvider<SearchFilterNotifier, SearchFilter>(
  SearchFilterNotifier.new,
);

class SearchFilterNotifier extends Notifier<SearchFilter> {
  @override
  SearchFilter build() => const SearchFilter();

  void updateQuery(String query) {
    if (state.query == query) return;
    state = state.copyWith(query: query);
  }

  void setSdk(String? sdk) {
    state = state.copyWith(sdk: sdk);
  }

  void togglePlatform(String platform) {
    final next = {...state.platforms};
    if (!next.remove(platform)) {
      next.add(platform);
    }
    state = state.copyWith(platforms: next);
  }

  void setPlatforms(Set<String> platforms) {
    state = state.copyWith(platforms: Set.unmodifiable(platforms));
  }

  void toggleFlutterFavoriteOnly() {
    state = state.copyWith(flutterFavoriteOnly: !state.flutterFavoriteOnly);
  }

  void setSort(SearchSort sort) {
    state = state.copyWith(sort: sort);
  }

  void applyFilter(SearchFilter filter) {
    state = filter;
  }

  void clearAll() {
    state = const SearchFilter();
  }
}

@immutable
class SearchResultsState {
  const SearchResultsState({
    required this.packages,
    required this.hasNext,
    required this.nextPage,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<PackageSummary> packages;
  final bool hasNext;
  final int nextPage;
  final bool isLoadingMore;
  final String? loadMoreError;

  SearchResultsState copyWith({
    List<PackageSummary>? packages,
    bool? hasNext,
    int? nextPage,
    bool? isLoadingMore,
    Object? loadMoreError = _sentinel,
  }) {
    return SearchResultsState(
      packages: packages ?? this.packages,
      hasNext: hasNext ?? this.hasNext,
      nextPage: nextPage ?? this.nextPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: identical(loadMoreError, _sentinel)
          ? this.loadMoreError
          : loadMoreError as String?,
    );
  }

  static const Object _sentinel = Object();
}

final searchResultsProvider =
    AsyncNotifierProvider<SearchResultsNotifier, SearchResultsState>(
  SearchResultsNotifier.new,
);

class SearchResultsNotifier extends AsyncNotifier<SearchResultsState> {
  @override
  Future<SearchResultsState> build() async {
    final filter = ref.watch(searchFilterProvider);
    final repo = ref.watch(packageRepositoryProvider);
    final result = await repo.searchPackages(filter, page: 1);
    return SearchResultsState(
      packages: result.packages,
      hasNext: result.hasNext,
      nextPage: result.nextPage,
    );
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.isLoadingMore || !current.hasNext) return;

    state = AsyncData(
      current.copyWith(isLoadingMore: true, loadMoreError: null),
    );

    try {
      final filter = ref.read(searchFilterProvider);
      final repo = ref.read(packageRepositoryProvider);
      final nextResult = await repo.searchPackages(
        filter,
        page: current.nextPage,
      );

      final existingNames = current.packages.map((p) => p.name).toSet();
      final merged = [
        ...current.packages,
        ...nextResult.packages.where((p) => !existingNames.contains(p.name)),
      ];

      state = AsyncData(
        SearchResultsState(
          packages: merged,
          hasNext: nextResult.hasNext,
          nextPage: nextResult.nextPage,
        ),
      );
    } catch (e) {
      state = AsyncData(
        current.copyWith(
          isLoadingMore: false,
          loadMoreError: 'Erro ao carregar mais pacotes.',
        ),
      );
    }
  }
}

final packageDetailProvider =
    FutureProvider.family<PackageDetail, String>((ref, name) async {
  final repo = ref.watch(packageRepositoryProvider);
  return repo.getPackageDetail(name);
});

typedef PackageDocsKey = ({
  String name,
  String version,
  String archiveUrl,
  String? repositoryUrl,
});

final packageDocsProvider =
    FutureProvider.family<PackageDocs, PackageDocsKey>((ref, key) async {
  final repo = ref.watch(packageRepositoryProvider);
  return repo.getPackageDocs(
    name: key.name,
    version: key.version,
    archiveUrl: key.archiveUrl,
    repositoryUrl: key.repositoryUrl,
  );
});
