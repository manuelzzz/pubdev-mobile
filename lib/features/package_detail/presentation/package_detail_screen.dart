import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/error_view.dart';
import '../../favorites/presentation/favorites_provider.dart';
import '../../packages/domain/package_models.dart';
import '../../packages/presentation/providers/package_providers.dart';

class PackageDetailScreen extends ConsumerWidget {
  const PackageDetailScreen({super.key, required this.packageName});

  final String packageName;

  Future<void> _openUrl(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Não foi possível abrir o link: $url'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(packageDetailProvider(packageName));
    final isFav = ref.watch(
      favoritesProvider.select((favs) => favs.contains(packageName)),
    );

    final pubDevUrl =
        'https://pub.dev/packages/${Uri.encodeComponent(packageName)}';

    return Scaffold(
      body: detailAsync.when(
        loading: () => Scaffold(
          appBar: AppBar(title: Text(packageName)),
          body: const Center(child: CircularProgressIndicator.adaptive()),
        ),
        error: (_, _) => Scaffold(
          appBar: AppBar(title: Text(packageName)),
          body: ErrorView(
            message: 'Não foi possível carregar os detalhes de "$packageName".',
            onRetry: () => ref.invalidate(packageDetailProvider(packageName)),
          ),
        ),
        data: (detail) {
          final info = detail.info;
          final score = detail.score;
          final pubspec = info.latest.pubspec;
          final installCmd = score.supportsFlutter
              ? 'flutter pub add ${info.name}'
              : 'dart pub add ${info.name}';

          return DefaultTabController(
            length: 4,
            child: NestedScrollView(
              headerSliverBuilder: (context, innerBoxIsScrolled) {
                return [
                  SliverAppBar(
                    pinned: true,
                    floating: false,
                    title: Text(
                      info.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    actions: [
                      IconButton(
                        tooltip: isFav
                            ? 'Remover dos favoritos'
                            : 'Adicionar aos favoritos',
                        onPressed: () {
                          ref
                              .read(favoritesProvider.notifier)
                              .toggle(info.name);
                        },
                        icon: Icon(
                          isFav
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: isFav ? Colors.redAccent : null,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Abrir no pub.dev',
                        onPressed: () => _openUrl(context, pubDevUrl),
                        icon: const Icon(Icons.open_in_new_rounded),
                      ),
                    ],
                  ),
                  SliverToBoxAdapter(
                    child: _DetailHeader(
                      detail: detail,
                      installCommand: installCmd,
                      onOpenReplacement: info.replacedBy == null
                          ? null
                          : () {
                              final encoded = Uri.encodeComponent(
                                info.replacedBy!,
                              );
                              context.push('/package/$encoded');
                            },
                    ),
                  ),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _TabBarDelegate(
                      TabBar(
                        isScrollable: false,
                        tabs: const [
                          Tab(text: 'README'),
                          Tab(text: 'Changelog'),
                          Tab(text: 'Versões'),
                          Tab(text: 'Info'),
                        ],
                        indicatorColor: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ];
              },
              body: TabBarView(
                children: [
                  _DocsTab(
                    docsKey: (
                      name: info.name,
                      version: info.latest.version,
                      archiveUrl: info.latest.archiveUrl,
                      repositoryUrl: pubspec.repository ?? pubspec.homepage,
                    ),
                    isChangelog: false,
                    onTapLink: (url) => _openUrl(context, url),
                  ),
                  _DocsTab(
                    docsKey: (
                      name: info.name,
                      version: info.latest.version,
                      archiveUrl: info.latest.archiveUrl,
                      repositoryUrl: pubspec.repository ?? pubspec.homepage,
                    ),
                    isChangelog: true,
                    onTapLink: (url) => _openUrl(context, url),
                  ),
                  _VersionsTab(versions: info.versions),
                  _InfoTab(
                    detail: detail,
                    pubDevUrl: pubDevUrl,
                    onOpenUrl: (url) => _openUrl(context, url),
                    onTapDependency: (depName) {
                      final encoded = Uri.encodeComponent(depName);
                      context.push('/package/$encoded');
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DetailHeader extends StatelessWidget {
  const _DetailHeader({
    required this.detail,
    required this.installCommand,
    this.onOpenReplacement,
  });

  final PackageDetail detail;
  final String installCommand;
  final VoidCallback? onOpenReplacement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final info = detail.info;
    final score = detail.score;
    final pubspec = info.latest.pubspec;

    final pointsText = (score.grantedPoints != null && score.maxPoints != null)
        ? '${score.grantedPoints}/${score.maxPoints}'
        : '--';

    final pointsColor = _pointsColor(score.grantedPoints, score.maxPoints);

    return Container(
      color: colorScheme.surface,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'v${info.latest.version}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              if (detail.publisherId != null)
                _Pill(
                  icon: Icons.verified_rounded,
                  label: detail.publisherId!,
                  color: AppTheme.verifiedGreen,
                ),
              if (score.isFlutterFavorite)
                _Pill(
                  icon: Icons.star_rounded,
                  label: 'Flutter Favorite',
                  color: colorScheme.primary,
                ),
              if (info.latest.published != null)
                Text(
                  'Publicado ${formatRelativeDate(info.latest.published)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          if (info.isDiscontinued) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.warningAmber.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.warningAmber.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppTheme.warningAmber,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pacote descontinuado',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.warningAmber,
                          ),
                        ),
                        if (info.replacedBy != null) ...[
                          const SizedBox(height: 4),
                          GestureDetector(
                            onTap: onOpenReplacement,
                            child: Text(
                              'Substituído por ${info.replacedBy}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                decoration: TextDecoration.underline,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (pubspec.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              pubspec.description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 14),
          // Copyable install command
          Material(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => copyToClipboard(
                context,
                installCommand,
                feedbackMessage: 'Comando copiado!',
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.terminal_rounded,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        installCommand,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Icon(
                      Icons.copy_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  value: formatCompactNumber(score.likeCount),
                  label: 'Likes',
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricTile(
                  value: pointsText,
                  label: 'Pub Points',
                  color: pointsColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricTile(
                  value: score.downloadCount30Days != null
                      ? formatCompactNumber(score.downloadCount30Days!)
                      : '--',
                  label: 'Downloads (30d)',
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          if (score.sdks.isNotEmpty || score.platforms.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final sdk in score.sdks)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.7,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      sdk.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                for (final platform in score.platforms)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      platform,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Color _pointsColor(int? granted, int? max) {
    if (granted == null || max == null || max == 0) return AppTheme.seedColor;
    final ratio = granted / max;
    if (ratio >= 0.8) return AppTheme.verifiedGreen;
    if (ratio >= 0.5) return AppTheme.warningAmber;
    return Colors.redAccent;
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  _TabBarDelegate(this.tabBar);

  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      elevation: overlapsContent ? 1 : 0,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) =>
      tabBar != oldDelegate.tabBar;
}

class _DocsTab extends ConsumerWidget {
  const _DocsTab({
    required this.docsKey,
    required this.isChangelog,
    required this.onTapLink,
  });

  final PackageDocsKey docsKey;
  final bool isChangelog;
  final void Function(String url) onTapLink;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docsAsync = ref.watch(packageDocsProvider(docsKey));

    return docsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator.adaptive()),
      error: (_, _) => ErrorView(
        message: 'Não foi possível carregar a documentação deste pacote.',
        onRetry: () => ref.invalidate(packageDocsProvider(docsKey)),
      ),
      data: (docs) {
        final content = isChangelog ? docs.changelog : docs.readme;
        if (content == null || content.trim().isEmpty) {
          return EmptyStateView(
            icon: Icons.description_outlined,
            title: isChangelog
                ? 'Changelog não disponível'
                : 'README não disponível',
            subtitle: 'Este pacote não incluiu este arquivo ou ele excede o limite de download.',
          );
        }

        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;
        final textTheme = theme.textTheme;

        return Markdown(
          data: content,
          selectable: true,
          padding: const EdgeInsets.all(16),
          onTapLink: (text, href, title) {
            if (href != null && href.isNotEmpty) {
              onTapLink(href);
            }
          },
          styleSheet: MarkdownStyleSheet(
            p: textTheme.bodyMedium,
            h1: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            h2: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            h3: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            h4: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            h5: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            h6: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            a: TextStyle(color: colorScheme.primary),
            code: textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              backgroundColor: colorScheme.surfaceContainerHighest.withValues(
                alpha: 0.5,
              ),
            ),
            codeblockDecoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            blockquoteDecoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(8),
              border: Border(
                left: BorderSide(color: colorScheme.primary, width: 3),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VersionsTab extends StatelessWidget {
  const _VersionsTab({required this.versions});

  final List<PackageVersion> versions;

  @override
  Widget build(BuildContext context) {
    if (versions.isEmpty) {
      return const EmptyStateView(
        icon: Icons.history_rounded,
        title: 'Nenhuma versão encontrada',
        subtitle: 'A lista de versões está vazia para este pacote.',
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: versions.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final version = versions[index];
        final sdkConstraint = version.pubspec.environment['sdk'];

        return Card(
          child: ListTile(
            title: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  version.version,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    decoration: version.retracted
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                if (index == 0)
                  _Pill(
                    icon: Icons.new_releases_outlined,
                    label: 'Mais recente',
                    color: colorScheme.primary,
                  ),
                if (version.isPreRelease)
                  const _Pill(
                    icon: Icons.science_outlined,
                    label: 'Pre-release',
                    color: AppTheme.warningAmber,
                  ),
                if (version.retracted)
                  const _Pill(
                    icon: Icons.block_rounded,
                    label: 'Retraída',
                    color: Colors.redAccent,
                  ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                [
                  formatPublishedDate(version.published),
                  if (sdkConstraint != null) 'Dart $sdkConstraint',
                ].join(' • '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InfoTab extends StatelessWidget {
  const _InfoTab({
    required this.detail,
    required this.pubDevUrl,
    required this.onOpenUrl,
    required this.onTapDependency,
  });

  final PackageDetail detail;
  final String pubDevUrl;
  final void Function(String url) onOpenUrl;
  final void Function(String depName) onTapDependency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final pubspec = detail.info.latest.pubspec;
    final score = detail.score;

    final links = <(String, String, IconData)>[
      ('Página no pub.dev', pubDevUrl, Icons.public_rounded),
      if (pubspec.repository != null)
        ('Repositório', pubspec.repository!, Icons.code_rounded),
      if (pubspec.homepage != null && pubspec.homepage != pubspec.repository)
        ('Homepage', pubspec.homepage!, Icons.home_outlined),
      if (pubspec.issueTracker != null)
        ('Issues', pubspec.issueTracker!, Icons.bug_report_outlined),
      if (pubspec.documentation != null)
        ('Documentação', pubspec.documentation!, Icons.menu_book_outlined),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pontuação (Pub Points)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (score.grantedPoints != null &&
                    score.maxPoints != null &&
                    score.maxPoints! > 0) ...[
                  LinearProgressIndicator(
                    value: (score.grantedPoints! / score.maxPoints!).clamp(
                      0.0,
                      1.0,
                    ),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${score.grantedPoints} de ${score.maxPoints} pontos concedidos',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ] else
                  Text(
                    'Pontuação indisponível no momento.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  'Links',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              for (final link in links)
                ListTile(
                  leading: Icon(link.$3, color: colorScheme.primary),
                  title: Text(link.$1),
                  subtitle: Text(
                    link.$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => onOpenUrl(link.$2),
                ),
            ],
          ),
        ),
        if (pubspec.environment.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ambiente (SDK)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final entry in pubspec.environment.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Text(
                            entry.key,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          Text(
                            entry.value,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (pubspec.dependencies.isNotEmpty) ...[
          const SizedBox(height: 12),
          _DependenciesCard(
            title: 'Dependências (${pubspec.dependencies.length})',
            dependencies: pubspec.dependencies,
            onTapDependency: onTapDependency,
          ),
        ],
        if (pubspec.devDependencies.isNotEmpty) ...[
          const SizedBox(height: 12),
          _DependenciesCard(
            title: 'Dev Dependencies (${pubspec.devDependencies.length})',
            dependencies: pubspec.devDependencies,
            onTapDependency: onTapDependency,
          ),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}

class _DependenciesCard extends StatelessWidget {
  const _DependenciesCard({
    required this.title,
    required this.dependencies,
    required this.onTapDependency,
  });

  final String title;
  final Map<String, String> dependencies;
  final void Function(String depName) onTapDependency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final entries = dependencies.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final entry in entries)
            ListTile(
              dense: true,
              title: Text(
                entry.key,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _isSdkDep(entry.key, entry.value)
                      ? colorScheme.onSurface
                      : colorScheme.primary,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    entry.value,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (!_isSdkDep(entry.key, entry.value)) ...[
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
              onTap: _isSdkDep(entry.key, entry.value)
                  ? null
                  : () => onTapDependency(entry.key),
            ),
        ],
      ),
    );
  }

  bool _isSdkDep(String name, String value) {
    return value.startsWith('sdk:') ||
        name == 'flutter' ||
        name == 'flutter_test' ||
        name == 'flutter_web_plugins' ||
        name == 'flutter_localizations';
  }
}
