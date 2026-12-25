import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pub_dev_mobile/app.dart';
import 'package:pub_dev_mobile/core/theme/theme_provider.dart';
import 'package:pub_dev_mobile/core/widgets/package_card.dart';
import 'package:pub_dev_mobile/features/packages/data/package_repository.dart';
import 'package:pub_dev_mobile/features/packages/domain/package_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePackageRepository implements PackageRepository {
  static final _sampleDetail = PackageDetail(
    info: PackageInfo(
      name: 'riverpod',
      latest: PackageVersion(
        version: '3.0.0',
        archiveUrl: 'https://pub.dev/packages/riverpod/versions/3.0.0.tar.gz',
        published: DateTime(2026, 11, 10),
        pubspec: const PubspecData(
          name: 'riverpod',
          version: '3.0.0',
          description: 'A reactive caching and data-binding framework.',
          repository: 'https://github.com/rrousselGit/riverpod',
          environment: {'sdk': '^3.7.0'},
          dependencies: {'meta': '^1.15.0'},
        ),
      ),
      versions: [
        PackageVersion(
          version: '3.0.0',
          archiveUrl: 'https://pub.dev/packages/riverpod/versions/3.0.0.tar.gz',
          published: DateTime(2026, 11, 10),
          pubspec: const PubspecData(
            name: 'riverpod',
            version: '3.0.0',
            description: 'A reactive caching and data-binding framework.',
          ),
        ),
      ],
    ),
    score: const PackageScore(
      grantedPoints: 160,
      maxPoints: 160,
      likeCount: 3100,
      downloadCount30Days: 950000,
      tags: [
        'is:flutter-favorite',
        'sdk:flutter',
        'sdk:dart',
        'platform:android',
      ],
    ),
    publisherId: 'dash-overflow.net',
  );

  static final _sampleSummary = PackageSummary.fromDetail(_sampleDetail);

  @override
  Future<SearchResultPage> searchPackages(
    SearchFilter filter, {
    int page = 1,
  }) async {
    return SearchResultPage(
      packages: [_sampleSummary],
      hasNext: false,
      nextPage: 2,
    );
  }

  @override
  Future<List<String>> getPublisherPackageNames(String publisherId) async {
    return publisherId == 'dash-overflow.net' ? const ['riverpod'] : const [];
  }

  @override
  Future<List<PackageSummary>> enrichPackages(
    List<String> names, {
    bool forceRefresh = false,
  }) async {
    return names.map((name) => _sampleSummary).toList(growable: false);
  }

  @override
  Future<PackageDetail> getPackageDetail(
    String name, {
    bool forceRefresh = false,
  }) async {
    return _sampleDetail;
  }

  @override
  Future<PackageDocs> getPackageDocs({
    required String name,
    required String version,
    required String archiveUrl,
    String? repositoryUrl,
  }) async {
    return const PackageDocs(
      readme: '# Riverpod\n\nSimple state management.',
      changelog: '## 3.0.0\n\n- Initial 3.0 release.',
    );
  }
}

void main() {
  testWidgets(
    'Home renders packages, opens detail tabs, and navigates bottom tabs',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            packageRepositoryProvider.overrideWithValue(
              _FakePackageRepository(),
            ),
          ],
          child: const PubDevApp(),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Descubra pacotes Dart & Flutter'), findsOneWidget);
      expect(find.text('Flutter Favorites'), findsOneWidget);
      expect(find.text('riverpod'), findsWidgets);

      // Tap the package card to open PackageDetailScreen.
      await tester.tap(find.text('riverpod').first);
      await tester.pumpAndSettle();

      expect(find.text('README'), findsOneWidget);
      expect(find.text('Changelog'), findsOneWidget);
      expect(find.text('Versões'), findsOneWidget);
      expect(find.text('Info'), findsOneWidget);
      expect(find.text('flutter pub add riverpod'), findsOneWidget);

      // Go back to Home.
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Navigate to Search tab.
      await tester.tap(find.text('Buscar'));
      await tester.pumpAndSettle();
      expect(find.text('Buscar pacotes'), findsOneWidget);

      // Navigate to Favorites tab (empty initially).
      await tester.tap(find.text('Favoritos'));
      await tester.pumpAndSettle();
      expect(find.text('Nenhum favorito ainda'), findsOneWidget);
    },
  );

  testWidgets('PackageCard does not overflow on narrow screens', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final longPackage = PackageSummary(
      name: 'very_long_package_name_example',
      latestVersion: '12.34.56',
      description: 'A package with large metrics to ensure no RenderFlex overflow occurs.',
      published: DateTime(2025, 1, 15),
      publisherId: 'verified.publisher.example.dev',
      score: const PackageScore(
        grantedPoints: 160,
        maxPoints: 160,
        likeCount: 14500,
        downloadCount30Days: 2450000,
        tags: [
          'is:flutter-favorite',
          'sdk:flutter',
          'sdk:dart',
          'platform:android',
          'platform:ios',
          'platform:web',
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: PackageCard(package: longPackage, onTap: () {}),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('very_long_package_name_example'), findsOneWidget);
    expect(find.text('14.5k'), findsOneWidget);
    expect(find.text('160/160'), findsOneWidget);
    expect(find.text('2.5M'), findsOneWidget);
  });
}
