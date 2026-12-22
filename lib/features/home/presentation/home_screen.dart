import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/theme_provider.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_shimmer_list.dart';
import '../../../core/widgets/package_card.dart';
import '../../packages/domain/package_models.dart';
import '../../packages/presentation/providers/package_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final homeAsync = ref.watch(homeSectionsProvider);

    final isDark = themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    void openSearchWithFilter(SearchFilter filter) {
      ref.read(searchFilterProvider.notifier).applyFilter(filter);
      context.go('/search');
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.inventory_2_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'pub.dev',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isDark ? 'Ativar tema claro' : 'Ativar tema escuro',
            onPressed: () {
              ref.read(themeModeProvider.notifier).toggleTheme();
            },
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(homeSectionsProvider);
          await ref.read(homeSectionsProvider.future);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Descubra pacotes Dart & Flutter',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Explore pacotes oficiais, favoritos da comunidade e lançamentos recentes direto do pub.dev.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Material(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => context.go('/search'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Buscar pacotes (ex: dio, riverpod, http)...',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            homeAsync.when(
              loading: () => const SliverToBoxAdapter(
                child: LoadingShimmerList(
                  itemCount: 4,
                  shrinkWrap: true,
                  padding: EdgeInsets.all(16),
                ),
              ),
              error: (error, _) => SliverFillRemaining(
                hasScrollBody: false,
                child: ErrorView(
                  message:
                      'Verifique sua conexão com a internet e tente novamente.',
                  onRetry: () => ref.invalidate(homeSectionsProvider),
                ),
              ),
              data: (sections) => SliverList(
                delegate: SliverChildListDelegate([
                  if (sections.flutterFavorites.isNotEmpty)
                    _HomeSection(
                      title: 'Flutter Favorites',
                      icon: Icons.star_rounded,
                      packages: sections.flutterFavorites,
                      onSeeMore: () => openSearchWithFilter(
                        const SearchFilter(flutterFavoriteOnly: true),
                      ),
                    ),
                  if (sections.popularFlutter.isNotEmpty)
                    _HomeSection(
                      title: 'Populares em Flutter',
                      icon: Icons.trending_up_rounded,
                      packages: sections.popularFlutter,
                      onSeeMore: () => openSearchWithFilter(
                        const SearchFilter(
                          sdk: 'flutter',
                          sort: SearchSort.relevance,
                        ),
                      ),
                    ),
                  if (sections.popularDart.isNotEmpty)
                    _HomeSection(
                      title: 'Populares em Dart',
                      icon: Icons.code_rounded,
                      packages: sections.popularDart,
                      onSeeMore: () => openSearchWithFilter(
                        const SearchFilter(
                          sdk: 'dart',
                          sort: SearchSort.relevance,
                        ),
                      ),
                    ),
                  if (sections.recentlyUpdated.isNotEmpty)
                    _HomeSection(
                      title: 'Atualizados recentemente',
                      icon: Icons.update_rounded,
                      packages: sections.recentlyUpdated,
                      onSeeMore: () => openSearchWithFilter(
                        const SearchFilter(sort: SearchSort.updated),
                      ),
                    ),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeSection extends StatelessWidget {
  const _HomeSection({
    required this.title,
    required this.icon,
    required this.packages,
    required this.onSeeMore,
  });

  final String title;
  final IconData icon;
  final List<PackageSummary> packages;
  final VoidCallback onSeeMore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(icon, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onSeeMore,
                  child: const Text('Ver mais'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (var i = 0; i < packages.length; i++) ...[
                  PackageCard(
                    package: packages[i],
                    onTap: () {
                      final encoded = Uri.encodeComponent(packages[i].name);
                      context.push('/package/$encoded');
                    },
                  ),
                  if (i < packages.length - 1) const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
