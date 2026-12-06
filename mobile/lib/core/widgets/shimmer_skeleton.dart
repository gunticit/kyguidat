import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'khodat_card.dart';

/// Light-mode shimmer block.
class ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const ShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.radius = AppRadius.sm,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceMuted,
      highlightColor: AppColors.surface,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

/// Skeleton placeholder for a featured real-estate listing card.
class PropertyCardSkeleton extends StatelessWidget {
  const PropertyCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const KhodatCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(width: double.infinity, height: 185, radius: 0),
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 110, height: 22),
                SizedBox(height: 10),
                ShimmerBox(width: double.infinity, height: 16),
                SizedBox(height: 6),
                ShimmerBox(width: 210, height: 14),
                SizedBox(height: 12),
                Row(
                  children: [
                    ShimmerBox(width: 72, height: 24, radius: 99),
                    SizedBox(width: 8),
                    ShimmerBox(width: 84, height: 24, radius: 99),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
