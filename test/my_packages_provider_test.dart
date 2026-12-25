import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pub_dev_mobile/core/theme/theme_provider.dart';
import 'package:pub_dev_mobile/features/my_packages/domain/my_packages_state.dart';
import 'package:pub_dev_mobile/features/my_packages/presentation/my_packages_provider.dart';
import 'package:pub_dev_mobile/features/packages/data/package_repository.dart';
import 'package:pub_dev_mobile/features/packages/domain/package_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFeedRepository implements PackageRepository {
  final Map<String, List<String>> publisherPackages = {
    'manuelzzz.dev': ['version_policy', 'version_policy_flutter'],
  };

  int enrichCalls = 0;
  bool lastForceRefresh = false;

  PackageSummary _summaryFor(String name) => PackageSummary(
    name: name,
    latestVersion: '1.0.0',
    description: 'Description for $name',
    score: const PackageScore(
      grantedPoints: 160,
      maxPoints: 160,
      likeCount: 10,
      downloadCount30Days: 500,
    ),
  );

  @override
  Future<List<String>> getPublisherPackageNames(String publisherId) async {
    return publisherPackages[publisherId] ?? const [];
  }

  @override
  Future<List<PackageSummary>> enrichPackages(
    List<String> names, {
    bool forceRefresh = false,
  }) async {
    enrichCalls++;
    lastForceRefresh = forceRefresh;
    return names.map(_summaryFor).toList(growable: false);
  }

  @override
  Future<PackageDetail> getPackageDetail(
    String name, {
    bool forceRefresh = false,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<PackageDocs> getPackageDocs({
    required String name,
    required String version,
    required String archiveUrl,
    String? repositoryUrl,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<SearchResultPage> searchPackages(
    SearchFilter filter, {
    int page = 1,
  }) async {
    throw UnimplementedError();
  }
}

void main() {
  group('MyPackagesNotifier', () {
    test('adds, deduplicates, normalizes, removes, restores, and persists packages and publishers', () async {
      SharedPreferences.setMockInitialValues({
        'my_tracked_packages': ['Version_Policy'],
        'my_tracked_publishers': ['publisher:Dart.Dev'],
      });
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final initial = container.read(myPackagesProvider);
      expect(initial.packages, {'version_policy'});
      expect(initial.publishers, {'dart.dev'});

      final notifier = container.read(myPackagesProvider.notifier);

      // Duplicate package (different casing/spaces) is ignored.
      expect(await notifier.addPackage('  VERSION_POLICY '), isFalse);
      expect(await notifier.addPackage('dio'), isTrue);
      expect(prefs.getStringList('my_tracked_packages'), [
        'dio',
        'version_policy',
      ]);

      // Duplicate publisher with prefix is ignored.
      expect(await notifier.addPublisher('publisher:dart.dev'), isFalse);
      expect(await notifier.addPublisher('manuelzzz.dev'), isTrue);
      expect(prefs.getStringList('my_tracked_publishers'), [
        'dart.dev',
        'manuelzzz.dev',
      ]);

      final snapshot = container.read(myPackagesProvider);

      // Remove package and publisher.
      expect(await notifier.removePackage('dio'), isTrue);
      expect(await notifier.removePublisher('dart.dev'), isTrue);
      expect(
        container.read(myPackagesProvider),
        const MyPackagesConfig(
          packages: {'version_policy'},
          publishers: {'manuelzzz.dev'},
        ),
      );

      // Restore previous state (Undo).
      await notifier.restore(snapshot);
      expect(container.read(myPackagesProvider), snapshot);
      expect(prefs.getStringList('my_tracked_packages'), [
        'dio',
        'version_policy',
      ]);
      expect(prefs.getStringList('my_tracked_publishers'), [
        'dart.dev',
        'manuelzzz.dev',
      ]);
    });
  });

  group('MyPackagesFeedNotifier', () {
    test('merges manual and publisher packages without duplicates and supports force refresh', () async {
      SharedPreferences.setMockInitialValues({
        'my_tracked_packages': ['version_policy', 'dio'],
        'my_tracked_publishers': ['manuelzzz.dev'],
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = _FakeFeedRepository();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          packageRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final feed = await container.read(myPackagesFeedProvider.future);
      expect(feed.packages.map((p) => p.name).toList(), [
        'dio',
        'version_policy',
        'version_policy_flutter',
      ]);
      expect(feed.publisherPackages['manuelzzz.dev'], [
        'version_policy',
        'version_policy_flutter',
      ]);
      expect(repo.lastForceRefresh, isFalse);

      await container.read(myPackagesFeedProvider.notifier).refresh();
      expect(repo.enrichCalls, 2);
      expect(repo.lastForceRefresh, isTrue);
    });
  });
}
