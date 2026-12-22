import 'package:flutter/material.dart';

class LoadingShimmerList extends StatelessWidget {
  const LoadingShimmerList({
    super.key,
    this.itemCount = 5,
    this.padding = const EdgeInsets.all(16),
    this.shrinkWrap = false,
  });

  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final placeholderColor =
        colorScheme.surfaceContainerHighest.withValues(alpha: 0.75);

    return ListView.separated(
      padding: padding,
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _SkeletonBox(
                      width: 140,
                      height: 18,
                      color: placeholderColor,
                    ),
                    const SizedBox(width: 8),
                    _SkeletonBox(
                      width: 48,
                      height: 18,
                      color: placeholderColor,
                    ),
                    const Spacer(),
                    _SkeletonBox(
                      width: 24,
                      height: 24,
                      borderRadius: 12,
                      color: placeholderColor,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SkeletonBox(
                  width: double.infinity,
                  height: 13,
                  color: placeholderColor,
                ),
                const SizedBox(height: 6),
                _SkeletonBox(
                  width: 220,
                  height: 13,
                  color: placeholderColor,
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _SkeletonBox(
                      width: 64,
                      height: 20,
                      color: placeholderColor,
                    ),
                    const SizedBox(width: 8),
                    _SkeletonBox(
                      width: 80,
                      height: 20,
                      color: placeholderColor,
                    ),
                    const SizedBox(width: 8),
                    _SkeletonBox(
                      width: 68,
                      height: 20,
                      color: placeholderColor,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  const _SkeletonBox({
    required this.width,
    required this.height,
    required this.color,
    this.borderRadius = 6,
  });

  final double width;
  final double height;
  final Color color;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}
