import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/network/upload_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/khodat_cached_image.dart';

/// Multi-image WebP uploader (max 20 photos) with cover selection and cancelable uploads.
class ConsignmentImagePicker extends ConsumerStatefulWidget {
  final List<String> imageUrls;
  final ValueChanged<List<String>> onChanged;
  final int maxImages;

  const ConsignmentImagePicker({
    super.key,
    required this.imageUrls,
    required this.onChanged,
    this.maxImages = 20,
  });

  @override
  ConsumerState<ConsignmentImagePicker> createState() =>
      _ConsignmentImagePickerState();
}

class _ConsignmentImagePickerState
    extends ConsumerState<ConsignmentImagePicker> {
  final _picker = ImagePicker();
  CancelToken? _uploadCancelToken;
  bool _uploading = false;
  double _uploadProgress = 0;

  @override
  void dispose() {
    _uploadCancelToken?.cancel();
    super.dispose();
  }

  int get _remainingSlots =>
      (widget.maxImages - widget.imageUrls.length).clamp(0, widget.maxImages);

  Future<void> _pickFromGallery() async {
    if (_uploading || _remainingSlots <= 0) return;
    try {
      final picked = await _picker.pickMultiImage(
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
        limit: _remainingSlots > 1 ? _remainingSlots : null,
      );
      if (picked.isEmpty || !mounted) return;
      final selected = picked.take(_remainingSlots).toList();
      await _uploadFiles(selected);
    } catch (e) {
      _showMessage('Không thể mở thư viện ảnh: ${parseApiError(e)}', isError: true);
    }
  }

  Future<void> _pickFromCamera() async {
    if (_uploading || _remainingSlots <= 0) return;
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 85,
      );
      if (photo == null || !mounted) return;
      await _uploadFiles([photo]);
    } catch (e) {
      _showMessage('Không thể mở máy ảnh: ${parseApiError(e)}', isError: true);
    }
  }

  Future<void> _uploadFiles(List<XFile> files) async {
    _uploadCancelToken?.cancel();
    final token = CancelToken();
    _uploadCancelToken = token;

    setState(() {
      _uploading = true;
      _uploadProgress = 0;
    });

    try {
      final repo = ref.read(uploadRepositoryProvider);
      final uploaded = files.length == 1
          ? [
              await repo.uploadOptimizedImage(
                files.first,
                directory: 'consignments',
                cancelToken: token,
                onSendProgress: _handleProgress,
              ),
            ]
          : await repo.uploadOptimizedImages(
              files,
              directory: 'consignments',
              cancelToken: token,
              onSendProgress: _handleProgress,
            );

      if (!mounted) return;
      final merged = [...widget.imageUrls, ...uploaded];
      widget.onChanged(merged.take(widget.maxImages).toList());
      _showMessage('Đã tải lên ${uploaded.length} ảnh tối ưu WebP.');
    } catch (e) {
      if (e is DioException && e.type == DioExceptionType.cancel) return;
      if (!mounted) return;
      _showMessage(parseApiError(e), isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _uploading = false;
          _uploadProgress = 0;
        });
      }
    }
  }

  void _handleProgress(int sent, int total) {
    if (!mounted || total <= 0) return;
    setState(() => _uploadProgress = (sent / total).clamp(0.0, 1.0));
  }

  void _setAsCover(int index) {
    if (index <= 0 || index >= widget.imageUrls.length) return;
    final next = List<String>.from(widget.imageUrls);
    final chosen = next.removeAt(index);
    next.insert(0, chosen);
    widget.onChanged(next);
  }

  void _removeAt(int index) {
    if (index < 0 || index >= widget.imageUrls.length) return;
    final next = List<String>.from(widget.imageUrls)..removeAt(index);
    widget.onChanged(next);
  }

  void _showMessage(String msg, {bool isError = false}) {
    if (!mounted || msg.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.error : AppColors.primaryDark,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.imageUrls;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Hình ảnh bất động sản (${images.length}/${widget.maxImages})',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            if (_uploading)
              TextButton(
                onPressed: () => _uploadCancelToken?.cancel(),
                child: const Text(
                  'Hủy tải',
                  style: TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Ảnh đầu tiên sẽ làm ảnh bìa. Tự động tối ưu chuẩn WebP.',
          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        const SizedBox(height: 10),
        if (_uploading) ...[
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(
              value: _uploadProgress > 0 ? _uploadProgress : null,
              minHeight: 6,
              backgroundColor: AppColors.surfaceMuted,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    (_uploading || _remainingSlots <= 0) ? null : _pickFromGallery,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Chọn từ thư viện'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    (_uploading || _remainingSlots <= 0) ? null : _pickFromCamera,
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: const Text('Chụp ảnh mới'),
              ),
            ),
          ],
        ),
        if (images.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: List.generate(images.length, (i) {
              final url = images[i];
              final isCover = i == 0;
              return Stack(
                children: [
                  GestureDetector(
                    onTap: isCover ? null : () => _setAsCover(i),
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.mdAll,
                        border: Border.all(
                          color: isCover ? AppColors.primary : AppColors.border,
                          width: isCover ? 2 : 1,
                        ),
                      ),
                      child: KhodatCachedImage(
                        imageUrl: url,
                        width: 92,
                        height: 92,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  if (isCover)
                    Positioned(
                      left: 4,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Ảnh bìa',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () => _removeAt(i),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ],
    );
  }
}
