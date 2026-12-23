import 'package:flutter_test/flutter_test.dart';
import 'package:pub_dev_mobile/features/packages/domain/package_models.dart';

void main() {
  group('PackageInfo.fromJson', () {
    test('parses string, map, and null dependencies safely and sorts versions newest-first', () {
      final json = {
        'name': 'demo_pkg',
        'isDiscontinued': false,
        'latest': {
          'version': '2.0.0',
          'archive_url':
              'https://pub.dev/packages/demo_pkg/versions/2.0.0.tar.gz',
          'published': '2026-10-01T12:00:00.000Z',
          'pubspec': {
            'name': 'demo_pkg',
            'version': '2.0.0',
            'description': 'A demo package for testing.',
            'repository': 'https://github.com/example/demo_pkg',
            'environment': {'sdk': '^3.5.0', 'flutter': '>=3.24.0'},
            'dependencies': {
              'flutter': {'sdk': 'flutter'},
              'http': '^1.2.0',
              'meta': null,
              'local_pkg': {'path': '../local_pkg'},
            },
            'dev_dependencies': {
              'flutter_test': {'sdk': 'flutter'},
              'lints': '^5.0.0',
            },
            'topics': ['http', 'utility'],
          },
        },
        'versions': [
          {
            'version': '1.0.0',
            'archive_url':
                'https://pub.dev/packages/demo_pkg/versions/1.0.0.tar.gz',
            'published': '2025-01-10T09:00:00.000Z',
            'pubspec': {
              'name': 'demo_pkg',
              'version': '1.0.0',
              'description': 'Initial release.',
            },
          },
          {
            'version': '2.0.0',
            'archive_url':
                'https://pub.dev/packages/demo_pkg/versions/2.0.0.tar.gz',
            'published': '2026-10-01T12:00:00.000Z',
            'pubspec': {
              'name': 'demo_pkg',
              'version': '2.0.0',
              'description': 'A demo package for testing.',
            },
          },
        ],
      };

      final info = PackageInfo.fromJson(json);

      expect(info.name, 'demo_pkg');
      expect(info.latest.version, '2.0.0');
      expect(info.versions.first.version, '2.0.0');
      expect(info.versions.last.version, '1.0.0');
      expect(info.latest.pubspec.dependencies['flutter'], 'sdk: flutter');
      expect(info.latest.pubspec.dependencies['http'], '^1.2.0');
      expect(info.latest.pubspec.dependencies['meta'], 'any');
      expect(
        info.latest.pubspec.dependencies['local_pkg'],
        'path: ../local_pkg',
      );
      expect(info.latest.pubspec.devDependencies['lints'], '^5.0.0');
      expect(info.latest.pubspec.topics, ['http', 'utility']);
    });
  });

  group('PackageScore.fromJson', () {
    test('extracts flutter favorite, sdks, and platforms from tags', () {
      final score = PackageScore.fromJson({
        'grantedPoints': 150,
        'maxPoints': 160,
        'likeCount': 4200,
        'downloadCount30Days': 1234567,
        'tags': [
          'is:flutter-favorite',
          'sdk:flutter',
          'sdk:dart',
          'platform:android',
          'platform:ios',
          'platform:web',
        ],
      });

      expect(score.grantedPoints, 150);
      expect(score.maxPoints, 160);
      expect(score.likeCount, 4200);
      expect(score.downloadCount30Days, 1234567);
      expect(score.isFlutterFavorite, isTrue);
      expect(score.supportsFlutter, isTrue);
      expect(score.sdks, ['flutter', 'dart']);
      expect(score.platforms, ['android', 'ios', 'web']);
    });
  });

  group('SearchFilter.buildQueryString', () {
    test('composes sdk, favorite, platforms, and query operators cleanly', () {
      const filter = SearchFilter(
        query: 'riverpod',
        sdk: 'flutter',
        flutterFavoriteOnly: true,
        platforms: {'ios', 'android'},
      );

      expect(
        filter.buildQueryString(),
        'sdk:flutter is:flutter-favorite platform:android platform:ios riverpod',
      );
    });

    test('returns empty string for default filter', () {
      expect(const SearchFilter().buildQueryString(), isEmpty);
    });
  });
}
