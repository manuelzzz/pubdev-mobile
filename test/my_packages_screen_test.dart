import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pub_dev_mobile/core/theme/theme_provider.dart';
import 'package:pub_dev_mobile/features/my_packages/presentation/my_packages_screen.dart';
import 'package:pub_dev_mobile/features/packages/data/package_repository.dart';
import 'package:pub_dev_mobile/features/packages/domain/package_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeMyPackagesRepository implements PackageRepository {
  final Map<String, PackageDetail> knownPackages = {
    'version_policy': _detailFor(
      'version_policy',
      publisherId: 'manuelzzz.dev',
    ),
    'version_policy_flutter': _detailFor(
      'version_policy_flutter',
      publisherId: 'manuelzzz.dev',
    ),
  };

  final Map<String, List<String>> knownPublishers = {
    'manuelzzz.dev': ['version_policy', 'version_policy_flutter'],
  };

  static PackageDetail _detailFor(String name, {String? publisherId}) {
    return PackageDetail(
      info: PackageInfo(
        name: name,
        latest: PackageVersion(
          version: '0.1.0',
          archiveUrl: 'https://pub.dev/packages/$name/versions/0.1.0.tar.gz',
          published: DateTime(2026, 12, 20),
          pubspec: PubspecData(
            name: name,
            version: '0.1.0',
            description: 'Package $name for testing.',
          ),
        ),
        versions: const [],
      ),
      score: const PackageScore(
        grantedPoints: 160,
        maxPoints: 160,
        likeCount: 42,
        downloadCount30Days: 1200,
        tags: ['sdk:dart', 'sdk:flutter'],
      ),
      publisherId: publisherId,
    );
  }

  @override
  Future<PackageDetail> getPackageDetail(
    String name, {
    bool forceRefresh = false,
  }) async {
    final detail = knownPackages[name];
    if (detail == null) {
      throw Exception('Not found: $name');
    }
    return detail;
  }

  @override
  Future<List<String>> getPublisherPackageNames(String publisherId) async {
    return knownPublishers[publisherId] ?? const [];
  }

  @override
  Future<List<PackageSummary>> enrichPackages(
    List<String> names, {
    bool forceRefresh = false,
  }) async {
    return [
      for (final name in names)
        if (knownPackages[name] != null)
          PackageSummary.fromDetail(knownPackages[name]!),
    ];
  }

  @override
  Future<PackageDocs> getPackageDocs({
    required String name,
    required String version,
    required String archiveUrl,
    String? repositoryUrl,
  }) async {
    return const PackageDocs();
  }

  @override
  Future<SearchResultPage> searchPackages(
    SearchFilter filter, {
    int page = 1,
  }) async {
    return const SearchResultPage(packages: [], hasNext: false, nextPage: 2);
  }
}

void main() {
  testWidgets(
    'MyPackagesScreen shows empty state, validates unknown package, adds valid package, and supports undo removal',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _FakeMyPackagesRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            packageRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(home: MyPackagesScreen()),
        ),
      );

      await tester.pumpAndSettle();

      // Empty state.
      expect(find.text('Acompanhe seus pacotes'), findsOneWidget);

      // Open add sheet.
      await tester.tap(find.text('Adicionar pacote ou publisher'));
      await tester.pumpAndSettle();

      // Try unknown package -> inline error.
      await tester.enterText(find.byType(TextField), 'non_existent_pkg');
      await tester.tap(find.text('Validar e adicionar pacote'));
      await tester.pumpAndSettle();
      expect(
        find.text('Pacote "non_existent_pkg" não encontrado no pub.dev.'),
        findsOneWidget,
      );

      // Enter valid package -> sheet closes and package renders.
      await tester.enterText(find.byType(TextField), 'version_policy');
      await tester.tap(find.text('Validar e adicionar pacote'));
      await tester.pumpAndSettle();

      expect(find.text('Pacotes acompanhados (1)'), findsOneWidget);
      expect(find.text('version_policy'), findsOneWidget);

      // Remove package and verify undo restores it.
      await tester.tap(find.text('Remover'));
      await tester.pumpAndSettle();

      expect(find.text('Acompanhe seus pacotes'), findsOneWidget);
      expect(find.text('Desfazer'), findsOneWidget);

      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      expect(find.text('version_policy'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('MyPackagesScreen imports packages by verified publisher', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = _FakeMyPackagesRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          packageRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(home: MyPackagesScreen()),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('Adicionar pacote ou publisher'));
    await tester.pumpAndSettle();

    // Switch to Publisher segment.
    await tester.tap(find.text('Publisher'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'manuelzzz.dev');
    await tester.tap(find.text('Importar pacotes do publisher'));
    await tester.pumpAndSettle();

    expect(find.text('Publishers vinculados'), findsOneWidget);
    expect(find.text('manuelzzz.dev (2)'), findsOneWidget);
    expect(find.text('Pacotes acompanhados (2)'), findsOneWidget);
    expect(find.text('version_policy'), findsOneWidget);
    expect(find.text('version_policy_flutter'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
