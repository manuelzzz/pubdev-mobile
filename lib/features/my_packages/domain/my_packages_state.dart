import 'package:flutter/foundation.dart';

import '../../packages/domain/package_models.dart';

@immutable
class MyPackagesConfig {
  const MyPackagesConfig({
    this.packages = const {},
    this.publishers = const {},
  });

  final Set<String> packages;
  final Set<String> publishers;

  bool get isEmpty => packages.isEmpty && publishers.isEmpty;

  MyPackagesConfig copyWith({Set<String>? packages, Set<String>? publishers}) {
    return MyPackagesConfig(
      packages: packages ?? this.packages,
      publishers: publishers ?? this.publishers,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MyPackagesConfig &&
        setEquals(other.packages, packages) &&
        setEquals(other.publishers, publishers);
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(packages),
    Object.hashAllUnordered(publishers),
  );
}

@immutable
class MyPackagesFeed {
  const MyPackagesFeed({
    required this.packages,
    required this.publisherPackages,
    required this.manualPackages,
  });

  final List<PackageSummary> packages;
  final Map<String, List<String>> publisherPackages;
  final Set<String> manualPackages;
}
