import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pub_dev_mobile/core/theme/theme_provider.dart';
import 'package:pub_dev_mobile/features/favorites/presentation/favorites_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('FavoritesNotifier toggles and persists favorite packages', () async {
    SharedPreferences.setMockInitialValues({
      'favorite_packages': ['dio'],
    });
    final prefs = await SharedPreferences.getInstance();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(favoritesProvider), {'dio'});

    await container.read(favoritesProvider.notifier).toggle('riverpod');
    expect(container.read(favoritesProvider), {'dio', 'riverpod'});
    expect(prefs.getStringList('favorite_packages'), ['dio', 'riverpod']);

    await container.read(favoritesProvider.notifier).toggle('dio');
    expect(container.read(favoritesProvider), {'riverpod'});
    expect(prefs.getStringList('favorite_packages'), ['riverpod']);
  });
}
