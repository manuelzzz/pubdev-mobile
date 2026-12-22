import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/favorites/presentation/favorites_provider.dart';
import '../../features/packages/domain/package_models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class PackageCard extends ConsumerWidget {
  const PackageCard({
    super.key,
    required this.package,
    required this.onTap,
  });

  final PackageSummary package;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isFav = ref.watch(
      favoritesProvider.select((favs) => favs.contains(package.name)),
    );

    final score = package.score;
    final pointsText = (score.grantedPoints != null && score.maxPoints != null)
        ? '${score.grantedPoints}/${score.maxPoints}'
        : '--';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              package.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colorScheme.primary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'v${package.latestVersion}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (package.publisherId != null ||
                            score.isFlutterFavorite ||
                            package.isDiscontinued) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (package.publisherId != null)
                                _SmallBadge(
                                  icon: Icons.verified_rounded,
                                  label: package.publisherId!,
                                  color: AppTheme.verifiedGreen,
                                ),
                              if (score.isFlutterFavorite)
                                _SmallBadge(
                                  icon: Icons.star_rounded,
                                  label: 'Flutter Favorite',
                                  color: colorScheme.primary,
                                ),
                              if (package.isDiscontinued)
                                _SmallBadge(
                                  icon: Icons.warning_amber_rounded,
                                  label: 'Descontinuado',
                                  color: AppTheme.warningAmber,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isFav
                        ? 'Remover dos favoritos'
                        : 'Adicionar aos favoritos',
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      ref
                          .read(favoritesProvider.notifier)
                          .toggle(package.name);
                    },
                    icon: Icon(
                      isFav
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFav
                          ? Colors.redAccent
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              if (package.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  package.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _MetricChip(
                    icon: Icons.thumb_up_alt_outlined,
                    value: formatCompactNumber(score.likeCount),
                    label: 'Likes',
                  ),
                  _MetricChip(
                    icon: Icons.workspace_premium_outlined,
                    value: pointsText,
                    label: 'Pontos',
                  ),
                  if (score.downloadCount30Days != null)
                    _MetricChip(
                      icon: Icons.download_outlined,
                      value: formatCompactNumber(score.downloadCount30Days!),
                      label: '30d',
                    ),
                  if (package.published != null)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          formatRelativeDate(package.published),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              if (score.sdks.isNotEmpty || score.platforms.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final sdk in score.sdks)
                      _TagChip(
                        label: sdk.toUpperCase(),
                        isPrimary: true,
                      ),
                    for (final platform in score.platforms.take(5))
                      _TagChip(label: platform),
                    if (score.platforms.length > 5)
                      _TagChip(label: '+${score.platforms.length - 5}'),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SmallBadge extends StatelessWidget {
  const _SmallBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: colorScheme.primary),
        const SizedBox(width: 4),
        Text(
          value,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 2),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    this.isPrimary = false,
  });

  final String label;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: isPrimary
            ? colorScheme.primaryContainer.withValues(alpha: 0.7)
            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: isPrimary
              ? colorScheme.onPrimaryContainer
              : colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
