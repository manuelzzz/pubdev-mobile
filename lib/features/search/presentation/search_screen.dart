import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_shimmer_list.dart';
import '../../../core/widgets/package_card.dart';
import '../../packages/domain/package_models.dart';
import '../../packages/presentation/providers/package_providers.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  static const List<String> _allPlatforms = [
    'android',
    'ios',
    'web',
    'macos',
    'windows',
    'linux',
  ];

  late final TextEditingController _controller;
  late final ScrollController _scrollController;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: ref.read(searchFilterProvider).query,
    );
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 320) {
      ref.read(searchResultsProvider.notifier).loadMore();
    }
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      ref.read(searchFilterProvider.notifier).updateQuery(value);
    });
  }

  void _submitQuery(String value) {
    _debounce?.cancel();
    ref.read(searchFilterProvider.notifier).updateQuery(value);
  }

  void _clearQuery() {
    _debounce?.cancel();
    _controller.clear();
    ref.read(searchFilterProvider.notifier).updateQuery('');
  }

  Future<void> _showPlatformFilterSheet(SearchFilter currentFilter) async {
    final selected = {...currentFilter.platforms};
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Filtrar por plataforma',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const Spacer(),
                        if (selected.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              setModalState(selected.clear);
                            },
                            child: const Text('Limpar'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final platform in _allPlatforms)
                          FilterChip(
                            label: Text(platform),
                            selected: selected.contains(platform),
                            onSelected: (isSelected) {
                              setModalState(() {
                                if (isSelected) {
                                  selected.add(platform);
                                } else {
                                  selected.remove(platform);
                                }
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          ref
                              .read(searchFilterProvider.notifier)
                              .setPlatforms(selected);
                          Navigator.of(context).pop();
                        },
                        child: const Text('Aplicar filtros'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showSortSheet(SearchSort currentSort) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Text(
                    'Ordenar por',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                for (final sort in SearchSort.values)
                  ListTile(
                    leading: Icon(
                      sort == currentSort
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: sort == currentSort
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                    title: Text(sort.label),
                    selected: sort == currentSort,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onTap: () {
                      ref.read(searchFilterProvider.notifier).setSort(sort);
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(searchFilterProvider);
    final resultsAsync = ref.watch(searchResultsProvider);

    // Keep text field in sync when filter is updated externally (e.g., from Home).
    ref.listen<SearchFilter>(searchFilterProvider, (prev, next) {
      if (prev?.query != next.query && _controller.text != next.query) {
        _controller.text = next.query;
        _controller.selection = TextSelection.fromPosition(
          TextPosition(offset: _controller.text.length),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Buscar pacotes',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (filter.hasActiveFilters || filter.query.isNotEmpty)
            TextButton(
              onPressed: () {
                _debounce?.cancel();
                _controller.clear();
                ref.read(searchFilterProvider.notifier).clearAll();
              },
              child: const Text('Limpar'),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onChanged: _onQueryChanged,
              onSubmitted: _submitQuery,
              decoration: InputDecoration(
                hintText: 'Ex: riverpod, dio, http, state...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _controller,
                  builder: (context, value, _) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return IconButton(
                      tooltip: 'Limpar busca',
                      onPressed: _clearQuery,
                      icon: const Icon(Icons.close_rounded),
                    );
                  },
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                ActionChip(
                  avatar: const Icon(Icons.sort_rounded, size: 16),
                  label: Text(filter.sort.label),
                  onPressed: () => _showSortSheet(filter.sort),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Todos'),
                  selected: filter.sdk == null,
                  onSelected: (_) =>
                      ref.read(searchFilterProvider.notifier).setSdk(null),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Flutter'),
                  selected: filter.sdk == 'flutter',
                  onSelected: (selected) => ref
                      .read(searchFilterProvider.notifier)
                      .setSdk(selected ? 'flutter' : null),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Dart'),
                  selected: filter.sdk == 'dart',
                  onSelected: (selected) => ref
                      .read(searchFilterProvider.notifier)
                      .setSdk(selected ? 'dart' : null),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  avatar: const Icon(Icons.star_rounded, size: 16),
                  label: const Text('Flutter Favorite'),
                  selected: filter.flutterFavoriteOnly,
                  onSelected: (_) => ref
                      .read(searchFilterProvider.notifier)
                      .toggleFlutterFavoriteOnly(),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.devices_rounded, size: 16),
                  label: Text(
                    filter.platforms.isEmpty
                        ? 'Plataformas'
                        : 'Plataformas (${filter.platforms.length})',
                  ),
                  onPressed: () => _showPlatformFilterSheet(filter),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: resultsAsync.when(
              loading: () => const LoadingShimmerList(),
              error: (_, _) => ErrorView(
                message: 'Erro ao buscar pacotes no pub.dev.',
                onRetry: () =>
                    ref.read(searchResultsProvider.notifier).refresh(),
              ),
              data: (state) {
                if (state.packages.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.search_off_rounded,
                    title: 'Nenhum pacote encontrado',
                    subtitle:
                        'Tente ajustar os termos de busca ou remover alguns filtros.',
                    actionLabel: 'Limpar filtros',
                    onAction: () {
                      _debounce?.cancel();
                      _controller.clear();
                      ref.read(searchFilterProvider.notifier).clearAll();
                    },
                  );
                }

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(searchResultsProvider.notifier).refresh(),
                  child: ListView.separated(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount:
                        state.packages.length + (state.hasNext || state.loadMoreError != null ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index >= state.packages.length) {
                        if (state.loadMoreError != null) {
                          return Center(
                            child: TextButton.icon(
                              onPressed: () => ref
                                  .read(searchResultsProvider.notifier)
                                  .loadMore(),
                              icon: const Icon(Icons.refresh_rounded),
                              label: Text(state.loadMoreError!),
                            ),
                          );
                        }
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: CircularProgressIndicator.adaptive(),
                          ),
                        );
                      }

                      final package = state.packages[index];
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
          ),
        ],
      ),
    );
  }
}
