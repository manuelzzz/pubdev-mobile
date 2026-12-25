import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_provider.dart';
import '../../packages/data/package_repository.dart';
import '../domain/my_packages_state.dart';

final myPackagesProvider =
    NotifierProvider<MyPackagesNotifier, MyPackagesConfig>(
      MyPackagesNotifier.new,
    );

class MyPackagesNotifier extends Notifier<MyPackagesConfig> {
  static const String _packagesStorageKey = 'my_tracked_packages';
  static const String _publishersStorageKey = 'my_tracked_publishers';

  @override
  MyPackagesConfig build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final savedPackages =
        prefs.getStringList(_packagesStorageKey) ?? const <String>[];
    final savedPublishers =
        prefs.getStringList(_publishersStorageKey) ?? const <String>[];

    return MyPackagesConfig(
      packages: Set.unmodifiable(
        savedPackages.map(_normalizePackageName).where((e) => e.isNotEmpty),
      ),
      publishers: Set.unmodifiable(
        savedPublishers.map(_normalizePublisherId).where((e) => e.isNotEmpty),
      ),
    );
  }

  static String normalizePackageName(String raw) => _normalizePackageName(raw);

  static String normalizePublisherId(String raw) => _normalizePublisherId(raw);

  static String _normalizePackageName(String raw) => raw.trim().toLowerCase();

  static String _normalizePublisherId(String raw) {
    var normalized = raw.trim().toLowerCase();
    if (normalized.startsWith('publisher:')) {
      normalized = normalized.substring('publisher:'.length).trim();
    }
    return normalized;
  }

  bool isTrackingPackage(String name) =>
      state.packages.contains(_normalizePackageName(name));

  bool isTrackingPublisher(String publisherId) =>
      state.publishers.contains(_normalizePublisherId(publisherId));

  Future<bool> addPackage(String name) async {
    final normalized = _normalizePackageName(name);
    if (normalized.isEmpty || state.packages.contains(normalized)) {
      return false;
    }
    final next = {...state.packages, normalized};
    state = state.copyWith(packages: Set.unmodifiable(next));
    await _persist();
    return true;
  }

  Future<bool> removePackage(String name) async {
    final normalized = _normalizePackageName(name);
    if (!state.packages.contains(normalized)) return false;
    final next = {...state.packages}..remove(normalized);
    state = state.copyWith(packages: Set.unmodifiable(next));
    await _persist();
    return true;
  }

  Future<bool> addPublisher(String publisherId) async {
    final normalized = _normalizePublisherId(publisherId);
    if (normalized.isEmpty || state.publishers.contains(normalized)) {
      return false;
    }
    final next = {...state.publishers, normalized};
    state = state.copyWith(publishers: Set.unmodifiable(next));
    await _persist();
    return true;
  }

  Future<bool> removePublisher(String publisherId) async {
    final normalized = _normalizePublisherId(publisherId);
    if (!state.publishers.contains(normalized)) return false;
    final next = {...state.publishers}..remove(normalized);
    state = state.copyWith(publishers: Set.unmodifiable(next));
    await _persist();
    return true;
  }

  Future<void> restore(MyPackagesConfig previous) async {
    state = previous;
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await Future.wait([
      prefs.setStringList(_packagesStorageKey, state.packages.toList()..sort()),
      prefs.setStringList(
        _publishersStorageKey,
        state.publishers.toList()..sort(),
      ),
    ]);
  }
}

final myPackagesFeedProvider =
    AsyncNotifierProvider<MyPackagesFeedNotifier, MyPackagesFeed>(
      MyPackagesFeedNotifier.new,
    );

class MyPackagesFeedNotifier extends AsyncNotifier<MyPackagesFeed> {
  @override
  Future<MyPackagesFeed> build() async {
    final config = ref.watch(myPackagesProvider);
    return _loadFeed(config, forceRefresh: false);
  }

  Future<void> refresh() async {
    final config = ref.read(myPackagesProvider);
    state = await AsyncValue.guard(() => _loadFeed(config, forceRefresh: true));
  }

  Future<MyPackagesFeed> _loadFeed(
    MyPackagesConfig config, {
    required bool forceRefresh,
  }) async {
    if (config.isEmpty) {
      return const MyPackagesFeed(
        packages: [],
        publisherPackages: {},
        manualPackages: {},
      );
    }

    final repo = ref.read(packageRepositoryProvider);
    final sortedPublishers = config.publishers.toList()..sort();

    final publisherEntries = await Future.wait(
      sortedPublishers.map((publisher) async {
        try {
          final names = await repo.getPublisherPackageNames(publisher);
          return MapEntry(publisher, names);
        } catch (_) {
          return MapEntry(publisher, const <String>[]);
        }
      }),
    );

    final publisherMap = Map<String, List<String>>.unmodifiable(
      Map.fromEntries(publisherEntries),
    );

    final allNames = <String>{
      ...config.packages,
      for (final list in publisherMap.values) ...list,
    }.toList()..sort();

    final summaries = await repo.enrichPackages(
      allNames,
      forceRefresh: forceRefresh,
    );

    return MyPackagesFeed(
      packages: List.unmodifiable(summaries),
      publisherPackages: publisherMap,
      manualPackages: config.packages,
    );
  }
}
