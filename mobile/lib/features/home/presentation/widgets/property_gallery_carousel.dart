import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/khodat_cached_image.dart';

/// Swipeable property image gallery with thumbnails and pinch-to-zoom lightbox.
class PropertyGalleryCarousel extends StatefulWidget {
  final List<String> images;

  const PropertyGalleryCarousel({super.key, required this.images});

  @override
  State<PropertyGalleryCarousel> createState() =>
      _PropertyGalleryCarouselState();
}

class _PropertyGalleryCarouselState extends State<PropertyGalleryCarousel> {
  final PageController _pageCtl = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageCtl.dispose();
    super.dispose();
  }

  void _openLightbox(int initialIndex) {
    if (widget.images.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _FullscreenGalleryLightbox(
          images: widget.images,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) {
      return AspectRatio(
        aspectRatio: 16 / 10,
        child: Container(
          color: AppColors.surfaceMuted,
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.landscape_outlined,
                    size: 44, color: AppColors.textMuted),
                SizedBox(height: 6),
                Text(
                  'Chưa có hình ảnh',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Stack(
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: PageView.builder(
                controller: _pageCtl,
                itemCount: widget.images.length,
                onPageChanged: (i) => setState(() => _currentIndex = i),
                itemBuilder: (_, index) => GestureDetector(
                  onTap: () => _openLightbox(index),
                  child: KhodatCachedImage(imageUrl: widget.images[index]),
                ),
              ),
            ),
            Positioned(
              right: 12,
              bottom: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.textPrimary.withValues(alpha: 0.72),
                  borderRadius: AppRadius.pillAll,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.photo_library_outlined,
                        color: Colors.white, size: 13),
                    const SizedBox(width: 5),
                    Text(
                      '${_currentIndex + 1} / ${widget.images.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (widget.images.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 60,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: widget.images.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final active = index == _currentIndex;
                return GestureDetector(
                  onTap: () {
                    _pageCtl.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 68,
                    decoration: BoxDecoration(
                      borderRadius: AppRadius.smAll,
                      border: Border.all(
                        color: active ? AppColors.primary : AppColors.border,
                        width: active ? 2 : 1,
                      ),
                    ),
                    child: KhodatCachedImage(
                      imageUrl: widget.images[index],
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _FullscreenGalleryLightbox extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const _FullscreenGalleryLightbox({
    required this.images,
    required this.initialIndex,
  });

  @override
  State<_FullscreenGalleryLightbox> createState() =>
      _FullscreenGalleryLightboxState();
}

class _FullscreenGalleryLightboxState
    extends State<_FullscreenGalleryLightbox> {
  late final PageController _ctl;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _ctl = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${_index + 1} / ${widget.images.length}',
          style: const TextStyle(color: Colors.white, fontSize: 15),
        ),
      ),
      body: PageView.builder(
        controller: _ctl,
        itemCount: widget.images.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 4,
          child: Center(
            child: KhodatCachedImage(
              imageUrl: widget.images[i],
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
