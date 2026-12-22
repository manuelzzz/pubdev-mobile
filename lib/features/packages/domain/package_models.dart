import 'package:flutter/foundation.dart';

@immutable
class PubspecData {
  const PubspecData({
    required this.name,
    required this.version,
    required this.description,
    this.homepage,
    this.repository,
    this.issueTracker,
    this.documentation,
    this.environment = const {},
    this.dependencies = const {},
    this.devDependencies = const {},
    this.topics = const [],
  });

  final String name;
  final String version;
  final String description;
  final String? homepage;
  final String? repository;
  final String? issueTracker;
  final String? documentation;
  final Map<String, String> environment;
  final Map<String, String> dependencies;
  final Map<String, String> devDependencies;
  final List<String> topics;

  factory PubspecData.fromJson(Map<String, dynamic> json) {
    final rawTopics = json['topics'];
    final topics = rawTopics is List
        ? rawTopics.whereType<String>().toList(growable: false)
        : const <String>[];

    return PubspecData(
      name: (json['name'] ?? '').toString(),
      version: (json['version'] ?? '').toString(),
      description: (json['description'] ?? '').toString().trim(),
      homepage: _asNonEmptyString(json['homepage']),
      repository: _asNonEmptyString(json['repository']),
      issueTracker: _asNonEmptyString(json['issue_tracker']),
      documentation: _asNonEmptyString(json['documentation']),
      environment: _parseStringMap(json['environment']),
      dependencies: _parseDependencyMap(json['dependencies']),
      devDependencies: _parseDependencyMap(json['dev_dependencies']),
      topics: topics,
    );
  }

  static String? _asNonEmptyString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }

  static Map<String, String> _parseStringMap(dynamic value) {
    if (value is! Map) return const {};
    final result = <String, String>{};
    for (final entry in value.entries) {
      final key = entry.key.toString();
      result[key] = entry.value == null ? 'any' : entry.value.toString();
    }
    return Map.unmodifiable(result);
  }

  static Map<String, String> _parseDependencyMap(dynamic value) {
    if (value is! Map) return const {};
    final result = <String, String>{};
    for (final entry in value.entries) {
      final key = entry.key.toString();
      final depValue = entry.value;
      if (depValue == null) {
        result[key] = 'any';
      } else if (depValue is String) {
        result[key] = depValue.trim().isEmpty ? 'any' : depValue.trim();
      } else if (depValue is Map) {
        if (depValue.containsKey('sdk')) {
          result[key] = 'sdk: ${depValue['sdk']}';
        } else if (depValue.containsKey('git')) {
          result[key] = 'git';
        } else if (depValue.containsKey('path')) {
          result[key] = 'path: ${depValue['path']}';
        } else if (depValue.containsKey('hosted')) {
          result[key] = 'hosted';
        } else {
          result[key] = depValue.entries
              .map((e) => '${e.key}: ${e.value}')
              .join(', ');
        }
      } else {
        result[key] = depValue.toString();
      }
    }
    return Map.unmodifiable(result);
  }
}

@immutable
class PackageVersion {
  const PackageVersion({
    required this.version,
    required this.pubspec,
    required this.archiveUrl,
    this.published,
    this.retracted = false,
  });

  final String version;
  final PubspecData pubspec;
  final String archiveUrl;
  final DateTime? published;
  final bool retracted;

  bool get isPreRelease => version.contains('-');

  factory PackageVersion.fromJson(Map<String, dynamic> json) {
    final pubspecJson = json['pubspec'];
    final pubspecMap = pubspecJson is Map<String, dynamic>
        ? pubspecJson
        : (pubspecJson is Map
            ? Map<String, dynamic>.from(pubspecJson)
            : <String, dynamic>{});

    final publishedRaw = json['published'];
    final published =
        publishedRaw is String ? DateTime.tryParse(publishedRaw) : null;

    return PackageVersion(
      version: (json['version'] ?? pubspecMap['version'] ?? '').toString(),
      pubspec: PubspecData.fromJson(pubspecMap),
      archiveUrl: (json['archive_url'] ?? '').toString(),
      published: published,
      retracted: json['retracted'] == true,
    );
  }
}

@immutable
class PackageInfo {
  const PackageInfo({
    required this.name,
    required this.latest,
    required this.versions,
    this.isDiscontinued = false,
    this.replacedBy,
  });

  final String name;
  final PackageVersion latest;
  final List<PackageVersion> versions;
  final bool isDiscontinued;
  final String? replacedBy;

  factory PackageInfo.fromJson(Map<String, dynamic> json) {
    final latestJson = json['latest'];
    final latestMap = latestJson is Map<String, dynamic>
        ? latestJson
        : (latestJson is Map
            ? Map<String, dynamic>.from(latestJson)
            : <String, dynamic>{});

    final rawVersions = json['versions'];
    final versions = <PackageVersion>[];
    if (rawVersions is List) {
      for (final item in rawVersions) {
        if (item is Map<String, dynamic>) {
          versions.add(PackageVersion.fromJson(item));
        } else if (item is Map) {
          versions.add(
            PackageVersion.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    // Sort newest first by published date (falling back to reversed API order).
    final hasDates = versions.any((v) => v.published != null);
    final sortedVersions = hasDates
        ? ([...versions]
          ..sort((a, b) {
            final ad = a.published ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bd = b.published ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bd.compareTo(ad);
          }))
        : versions.reversed.toList(growable: false);

    return PackageInfo(
      name: (json['name'] ?? '').toString(),
      latest: PackageVersion.fromJson(latestMap),
      versions: List.unmodifiable(sortedVersions),
      isDiscontinued: json['isDiscontinued'] == true,
      replacedBy: json['replacedBy']?.toString(),
    );
  }
}

@immutable
class PackageScore {
  const PackageScore({
    this.grantedPoints,
    this.maxPoints,
    this.likeCount = 0,
    this.downloadCount30Days,
    this.tags = const [],
  });

  final int? grantedPoints;
  final int? maxPoints;
  final int likeCount;
  final int? downloadCount30Days;
  final List<String> tags;

  bool get isFlutterFavorite => tags.contains('is:flutter-favorite');

  List<String> get sdks => tags
      .where((tag) => tag.startsWith('sdk:'))
      .map((tag) => tag.substring(4))
      .toList(growable: false);

  List<String> get platforms => tags
      .where((tag) => tag.startsWith('platform:'))
      .map((tag) => tag.substring(9))
      .toList(growable: false);

  bool get supportsFlutter => sdks.contains('flutter');

  factory PackageScore.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'];
    final tags = rawTags is List
        ? rawTags.whereType<String>().toList(growable: false)
        : const <String>[];

    return PackageScore(
      grantedPoints: _asInt(json['grantedPoints']),
      maxPoints: _asInt(json['maxPoints']),
      likeCount: _asInt(json['likeCount']) ?? 0,
      downloadCount30Days: _asInt(json['downloadCount30Days']),
      tags: List.unmodifiable(tags),
    );
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}

@immutable
class PackageSummary {
  const PackageSummary({
    required this.name,
    required this.latestVersion,
    required this.description,
    required this.score,
    this.published,
    this.publisherId,
    this.isDiscontinued = false,
  });

  final String name;
  final String latestVersion;
  final String description;
  final DateTime? published;
  final String? publisherId;
  final bool isDiscontinued;
  final PackageScore score;

  factory PackageSummary.fromDetail(PackageDetail detail) {
    return PackageSummary(
      name: detail.info.name,
      latestVersion: detail.info.latest.version,
      description: detail.info.latest.pubspec.description,
      published: detail.info.latest.published,
      publisherId: detail.publisherId,
      isDiscontinued: detail.info.isDiscontinued,
      score: detail.score,
    );
  }
}

@immutable
class PackageDetail {
  const PackageDetail({
    required this.info,
    required this.score,
    this.publisherId,
  });

  final PackageInfo info;
  final PackageScore score;
  final String? publisherId;
}

@immutable
class PackageDocs {
  const PackageDocs({
    this.readme,
    this.changelog,
  });

  final String? readme;
  final String? changelog;
}

enum SearchSort {
  relevance('top', 'Relevância'),
  updated('updated', 'Atualizados'),
  likes('like', 'Likes'),
  points('points', 'Pub Points'),
  downloads('downloads', 'Downloads');

  const SearchSort(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

@immutable
class SearchFilter {
  const SearchFilter({
    this.query = '',
    this.sdk,
    this.platforms = const {},
    this.flutterFavoriteOnly = false,
    this.sort = SearchSort.relevance,
  });

  final String query;
  final String? sdk; // 'flutter' | 'dart' | null
  final Set<String> platforms;
  final bool flutterFavoriteOnly;
  final SearchSort sort;

  bool get hasActiveFilters =>
      sdk != null ||
      platforms.isNotEmpty ||
      flutterFavoriteOnly ||
      sort != SearchSort.relevance;

  SearchFilter copyWith({
    String? query,
    Object? sdk = _sentinel,
    Set<String>? platforms,
    bool? flutterFavoriteOnly,
    SearchSort? sort,
  }) {
    return SearchFilter(
      query: query ?? this.query,
      sdk: identical(sdk, _sentinel) ? this.sdk : sdk as String?,
      platforms: platforms ?? this.platforms,
      flutterFavoriteOnly: flutterFavoriteOnly ?? this.flutterFavoriteOnly,
      sort: sort ?? this.sort,
    );
  }

  String buildQueryString() {
    final parts = <String>[];
    if (sdk != null && sdk!.isNotEmpty) {
      parts.add('sdk:$sdk');
    }
    if (flutterFavoriteOnly) {
      parts.add('is:flutter-favorite');
    }
    final sortedPlatforms = platforms.toList()..sort();
    for (final platform in sortedPlatforms) {
      parts.add('platform:$platform');
    }
    final trimmedQuery = query.trim();
    if (trimmedQuery.isNotEmpty) {
      parts.add(trimmedQuery);
    }
    return parts.join(' ');
  }

  static const Object _sentinel = Object();

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SearchFilter &&
        other.query == query &&
        other.sdk == sdk &&
        setEquals(other.platforms, platforms) &&
        other.flutterFavoriteOnly == flutterFavoriteOnly &&
        other.sort == sort;
  }

  @override
  int get hashCode => Object.hash(
        query,
        sdk,
        Object.hashAllUnordered(platforms),
        flutterFavoriteOnly,
        sort,
      );
}

@immutable
class SearchResultPage {
  const SearchResultPage({
    required this.packages,
    required this.hasNext,
    required this.nextPage,
  });

  final List<PackageSummary> packages;
  final bool hasNext;
  final int nextPage;
}
