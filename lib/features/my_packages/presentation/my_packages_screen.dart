import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_shimmer_list.dart';
import '../../../core/widgets/package_card.dart';
import '../../packages/data/package_repository.dart';
import 'my_packages_provider.dart';

class MyPackagesScreen extends ConsumerWidget {
  const MyPackagesScreen({super.key});

  Future<void> _openAddSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => const _AddTrackedItemSheet(),
    );
  }

  Future<void> _removeManualPackage(
    BuildContext context,
    WidgetRef ref,
    String packageName,
  ) async {
    final previous = ref.read(myPackagesProvider);
    await ref.read(myPackagesProvider.notifier).removePackage(packageName);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"$packageName" removido de Meus Pacotes.'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Desfazer',
            onPressed: () {
              ref.read(myPackagesProvider.notifier).restore(previous);
            },
          ),
        ),
      );
  }

  Future<void> _removePublisher(
    BuildContext context,
    WidgetRef ref,
    String publisherId,
  ) async {
    final previous = ref.read(myPackagesProvider);
    await ref.read(myPackagesProvider.notifier).removePublisher(publisherId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Publisher "$publisherId" desvinculado.'),
          behavior: SnackBarBehavior.floating,
          action: SnackBarAction(
            label: 'Desfazer',
            onPressed: () {
              ref.read(myPackagesProvider.notifier).restore(previous);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(myPackagesProvider);
    final feedAsync = ref.watch(myPackagesFeedProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Meus Pacotes',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Adicionar pacote ou publisher',
            onPressed: () => _openAddSheet(context),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      floatingActionButton: config.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openAddSheet(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Adicionar'),
            ),
      body: config.isEmpty
          ? EmptyStateView(
              icon: Icons.inventory_2_outlined,
              title: 'Acompanhe seus pacotes',
              subtitle: 'Adicione pacotes publicados no pub.dev por nome ou vincule um publisher verificado para acompanhar tudo em um só lugar.',
              actionLabel: 'Adicionar pacote ou publisher',
              onAction: () => _openAddSheet(context),
            )
          : feedAsync.when(
              loading: () => const LoadingShimmerList(itemCount: 4),
              error: (_, _) => ErrorView(
                message:
                    'Não foi possível sincronizar seus pacotes no pub.dev.',
                onRetry: () =>
                    ref.read(myPackagesFeedProvider.notifier).refresh(),
              ),
              data: (feed) {
                final publishers = config.publishers.toList()..sort();

                return RefreshIndicator(
                  onRefresh: () =>
                      ref.read(myPackagesFeedProvider.notifier).refresh(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    children: [
                      if (publishers.isNotEmpty) ...[
                        Text(
                          'Publishers vinculados',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final publisher in publishers)
                              InputChip(
                                avatar: const Icon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: AppTheme.verifiedGreen,
                                ),
                                label: Text(
                                  '$publisher (${feed.publisherPackages[publisher]?.length ?? 0})',
                                ),
                                deleteButtonTooltipMessage:
                                    'Desvincular $publisher',
                                onDeleted: () =>
                                    _removePublisher(context, ref, publisher),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                      Row(
                        children: [
                          Text(
                            'Pacotes acompanhados (${feed.packages.length})',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Puxe para atualizar',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (feed.packages.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 32),
                          child: EmptyStateView(
                            icon: Icons.cloud_off_rounded,
                            title: 'Nenhum pacote encontrado',
                            subtitle: 'Os itens configurados não retornaram pacotes publicados. Puxe para tentar novamente.',
                          ),
                        )
                      else
                        for (var i = 0; i < feed.packages.length; i++) ...[
                          _TrackedPackageItem(
                            isManual: feed.manualPackages.contains(
                              feed.packages[i].name.toLowerCase(),
                            ),
                            onRemoveManual: () => _removeManualPackage(
                              context,
                              ref,
                              feed.packages[i].name,
                            ),
                            child: PackageCard(
                              package: feed.packages[i],
                              onTap: () {
                                final encoded = Uri.encodeComponent(
                                  feed.packages[i].name,
                                );
                                context.push('/package/$encoded');
                              },
                            ),
                          ),
                          if (i < feed.packages.length - 1)
                            const SizedBox(height: 12),
                        ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _TrackedPackageItem extends StatelessWidget {
  const _TrackedPackageItem({
    required this.isManual,
    required this.onRemoveManual,
    required this.child,
  });

  final bool isManual;
  final VoidCallback onRemoveManual;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!isManual) return child;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        child,
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: colorScheme.onSurfaceVariant,
            ),
            onPressed: onRemoveManual,
            icon: const Icon(Icons.delete_outline_rounded, size: 16),
            label: const Text('Remover'),
          ),
        ),
      ],
    );
  }
}

enum _TrackMode { package, publisher }

class _AddTrackedItemSheet extends ConsumerStatefulWidget {
  const _AddTrackedItemSheet();

  @override
  ConsumerState<_AddTrackedItemSheet> createState() =>
      _AddTrackedItemSheetState();
}

class _AddTrackedItemSheetState extends ConsumerState<_AddTrackedItemSheet> {
  final _controller = TextEditingController();
  _TrackMode _mode = _TrackMode.package;
  bool _isSubmitting = false;
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final raw = _controller.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _errorText = _mode == _TrackMode.package
            ? 'Informe o nome do pacote.'
            : 'Informe o domínio do publisher.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final notifier = ref.read(myPackagesProvider.notifier);
    final repo = ref.read(packageRepositoryProvider);

    try {
      if (_mode == _TrackMode.package) {
        final name = MyPackagesNotifier.normalizePackageName(raw);
        if (notifier.isTrackingPackage(name)) {
          setState(() {
            _isSubmitting = false;
            _errorText = 'O pacote "$name" já está em Meus Pacotes.';
          });
          return;
        }

        await repo.getPackageDetail(name);
        await notifier.addPackage(name);

        if (!mounted) return;
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text('Pacote "$name" adicionado a Meus Pacotes.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
      } else {
        final publisher = MyPackagesNotifier.normalizePublisherId(raw);
        if (notifier.isTrackingPublisher(publisher)) {
          setState(() {
            _isSubmitting = false;
            _errorText = 'O publisher "$publisher" já está vinculado.';
          });
          return;
        }

        final foundPackages = await repo.getPublisherPackageNames(publisher);
        if (foundPackages.isEmpty) {
          setState(() {
            _isSubmitting = false;
            _errorText =
                'Nenhum pacote encontrado para o publisher "$publisher".';
          });
          return;
        }

        await notifier.addPublisher(publisher);

        if (!mounted) return;
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Publisher "$publisher" vinculado (${foundPackages.length} pacote${foundPackages.length == 1 ? '' : 's'}).',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorText = _mode == _TrackMode.package
            ? 'Pacote "$raw" não encontrado no pub.dev.'
            : 'Não foi possível validar o publisher "$raw".';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Adicionar a Meus Pacotes',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<_TrackMode>(
              segments: const [
                ButtonSegment(
                  value: _TrackMode.package,
                  icon: Icon(Icons.inventory_2_outlined),
                  label: Text('Pacote'),
                ),
                ButtonSegment(
                  value: _TrackMode.publisher,
                  icon: Icon(Icons.verified_outlined),
                  label: Text('Publisher'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: _isSubmitting
                  ? null
                  : (selection) {
                      setState(() {
                        _mode = selection.first;
                        _errorText = null;
                      });
                    },
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              enabled: !_isSubmitting,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: _mode == _TrackMode.package
                    ? 'Nome do pacote no pub.dev'
                    : 'Domínio do publisher verificado',
                hintText: _mode == _TrackMode.package
                    ? 'ex: version_policy, dio'
                    : 'ex: dart.dev, dash-overflow.net',
                errorText: _errorText,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                _mode == _TrackMode.package
                    ? 'Validar e adicionar pacote'
                    : 'Importar pacotes do publisher',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
