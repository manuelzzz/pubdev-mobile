import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_shimmer_list.dart';
import '../../../core/widgets/package_card.dart';
import 'favorites_provider.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteNames = ref.watch(favoritesProvider);
    final favoritesAsync = ref.watch(favoritePackagesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Favoritos',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: favoriteNames.isEmpty
          ? EmptyStateView(
              icon: Icons.favorite_border_rounded,
              title: 'Nenhum favorito ainda',
              subtitle:
                  'Toque no ícone de coração em qualquer pacote para salvá-lo aqui e acessar rapidamente.',
              actionLabel: 'Explorar pacotes',
              onAction: () => context.go('/search'),
            )
          : favoritesAsync.when(
              loading: () => const LoadingShimmerList(itemCount: 3),
              error: (_, _) => ErrorView(
                message: 'Não foi possível carregar seus pacotes favoritos.',
                onRetry: () => ref.invalidate(favoritePackagesProvider),
              ),
              data: (packages) {
                if (packages.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.cloud_off_rounded,
                    title: 'Sem detalhes disponíveis',
                    subtitle:
                        'Não foi possível obter os metadados dos favoritos agora.',
                    actionLabel: 'Tentar novamente',
                    onAction: () => ref.invalidate(favoritePackagesProvider),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(favoritePackagesProvider);
                    await ref.read(favoritePackagesProvider.future);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: packages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final package = packages[index];
                      return PackageCard(
                        package: package,
                        onTap: () {
                          final encoded = Uri.encodeComponent(package.name);
                          context.push('/package/$encoded');
                        },
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
