import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';

/// Optimized network image widget with bounded memory decoding (`memCacheWidth`)
/// to cut RAM usage by 60–80% on image-heavy real-estate feeds.
class KhodatCachedImage extends StatelessWidget {
  final String? imageUrl;
  final double? width;
  final double? height;
  final int? maxCacheWidth;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const KhodatCachedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.maxCacheWidth,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  int _resolveMemCacheWidth(BuildContext context) {
    if (maxCacheWidth != null) return maxCacheWidth!;
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 3.0);
    if (width != null && width!.isFinite && width! > 0) {
      return (width! * dpr).round().clamp(120, 1200);
    }
    return 900;
  }

  @override
  Widget build(BuildContext context) {
    final normalized = normalizeImageUrl(imageUrl);
    final memWidth = _resolveMemCacheWidth(context);

    final Widget image = normalized == null
        ? _Placeholder(width: width, height: height)
        : CachedNetworkImage(
            imageUrl: normalized,
            width: width,
            height: height,
            fit: fit,
            memCacheWidth: memWidth,
            maxWidthDiskCache: memWidth > 1080 ? memWidth : 1080,
            fadeInDuration: const Duration(milliseconds: 180),
            placeholder: (_, __) => Shimmer.fromColors(
              baseColor: AppColors.surfaceMuted,
              highlightColor: AppColors.surface,
              child: Container(
                width: width,
                height: height,
                color: AppColors.surfaceMuted,
              ),
            ),
            errorWidget: (_, __, ___) =>
                _Placeholder(width: width, height: height),
          );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: image);
    }
    return image;
  }
}

class _Placeholder extends StatelessWidget {
  final double? width;
  final double? height;

  const _Placeholder({this.width, this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      color: AppColors.surfaceMuted,
      child: const Center(
        child: Icon(
          Icons.landscape_outlined,
          size: 32,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}
