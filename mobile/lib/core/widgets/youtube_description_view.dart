import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../security/safe_url_launcher.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'khodat_cached_image.dart';

/// Matches standard YouTube video URLs (watch, youtu.be, shorts, embed, live).
final RegExp _youtubeUrlPattern = RegExp(
  r'https?://(?:www\.|m\.)?(?:youtube\.com/(?:watch\?[^\s<>"\)\]]*v=|shorts/|embed/|live/)|youtu\.be/)([a-zA-Z0-9_-]{11})(?:[^\s<>"\)\]]*)?',
  caseSensitive: false,
);

/// Extracts the 11-character YouTube video ID from a URL, or null if not a valid YouTube link.
String? extractYoutubeVideoId(String? rawUrl) {
  if (rawUrl == null || rawUrl.trim().isEmpty) return null;
  final match = _youtubeUrlPattern.firstMatch(rawUrl.trim());
  return match?.group(1);
}

/// Returns true if [rawUrl] is a valid YouTube video URL.
bool isValidYoutubeUrl(String? rawUrl) => extractYoutubeVideoId(rawUrl) != null;

/// Extracts all unique `(url, videoId)` YouTube video links found in [text].
List<(String url, String videoId)> extractYoutubeLinks(String text) {
  if (text.trim().isEmpty) return const [];
  final seenIds = <String>{};
  final results = <(String, String)>[];
  for (final match in _youtubeUrlPattern.allMatches(text)) {
    final url = match.group(0);
    final videoId = match.group(1);
    if (url != null && videoId != null && seenIds.add(videoId)) {
      results.add((url, videoId));
    }
  }
  return results;
}

/// Renders listing description text with clickable YouTube URLs and rich YouTube video preview cards.
class YoutubeDescriptionView extends StatefulWidget {
  final String text;
  final TextStyle? textStyle;

  const YoutubeDescriptionView({
    super.key,
    required this.text,
    this.textStyle,
  });

  @override
  State<YoutubeDescriptionView> createState() => _YoutubeDescriptionViewState();
}

class _YoutubeDescriptionViewState extends State<YoutubeDescriptionView> {
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  void _clearRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  List<InlineSpan> _buildSpans(String text, TextStyle? baseStyle) {
    _clearRecognizers();
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in _youtubeUrlPattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      final url = match.group(0)!;
      final recognizer = TapGestureRecognizer()
        ..onTap = () => safeLaunchExternalUrl(url);
      _recognizers.add(recognizer);

      spans.add(
        TextSpan(
          text: url,
          recognizer: recognizer,
          style: (baseStyle ?? const TextStyle()).copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
            decorationColor: AppColors.primary,
          ),
        ),
      );
      cursor = match.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final baseStyle = widget.textStyle ??
        Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.6);
    final videos = extractYoutubeLinks(widget.text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            style: baseStyle,
            children: _buildSpans(widget.text, baseStyle),
          ),
        ),
        if (videos.isNotEmpty) ...[
          const SizedBox(height: 14),
          ...videos.map(
            (video) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _YoutubeVideoCard(
                url: video.$1,
                videoId: video.$2,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _YoutubeVideoCard extends StatelessWidget {
  final String url;
  final String videoId;

  const _YoutubeVideoCard({
    required this.url,
    required this.videoId,
  });

  @override
  Widget build(BuildContext context) {
    final thumbnailUrl = 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';

    return Material(
      color: AppColors.surfaceMuted,
      borderRadius: AppRadius.mdAll,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => safeLaunchExternalUrl(url),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  KhodatCachedImage(
                    imageUrl: thumbnailUrl,
                    fit: BoxFit.cover,
                  ),
                  Container(
                    color: Colors.black.withValues(alpha: 0.28),
                  ),
                  Center(
                    child: Container(
                      width: 60,
                      height: 42,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF0000),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x55000000),
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.smart_display_rounded,
                    color: Color(0xFFFF0000),
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Xem video bất động sản trên YouTube',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
