import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_provider.dart';
import '../../packages/data/package_repository.dart';
import '../../packages/domain/package_models.dart';

final favoritesProvider = NotifierProvider<FavoritesNotifier, Set<String>>(
  FavoritesNotifier.new,
);

class FavoritesNotifier extends Notifier<Set<String>> {
  static const String _storageKey = 'favorite_packages';

  @override
  Set<String> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final saved = prefs.getStringList(_storageKey) ?? const <String>[];
    return Set.unmodifiable(saved);
  }

  bool isFavorite(String packageName) => state.contains(packageName);

  Future<void> toggle(String packageName) async {
    final next = {...state};
    if (!next.remove(packageName)) {
      next.add(packageName);
    }
    state = Set.unmodifiable(next);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setStringList(_storageKey, next.toList()..sort());
  }
}

final favoritePackagesProvider = FutureProvider<List<PackageSummary>>((
  ref,
) async {
  final favoriteNames = ref.watch(favoritesProvider);
  if (favoriteNames.isEmpty) {
    return const <PackageSummary>[];
  }
  final repo = ref.watch(packageRepositoryProvider);
  final sortedNames = favoriteNames.toList()..sort();
  return repo.enrichPackages(sortedNames);
});
