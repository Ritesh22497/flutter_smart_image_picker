import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/smart_image_models.dart';

/// Cross-platform preview widget for a [SmartPickedImage].
///
/// Renders from preloaded [SmartPickedImage.bytes] when available (including on
/// Web) or falls back to `Image.file` on IO platforms. Supports optional remove
/// and re-crop action buttons as well as a compressed size badge.
class SmartPickedImagePreview extends StatelessWidget {
  /// The picked image to render.
  final SmartPickedImage image;

  /// Optional fixed width of the preview container.
  final double? width;

  /// Optional fixed height of the preview container.
  final double? height;

  /// How the image should be inscribed into the box.
  final BoxFit fit;

  /// Border radius applied when [isCircular] is `false`.
  final BorderRadius borderRadius;

  /// Whether to clip the preview as a circle (useful for avatars).
  final bool isCircular;

  /// Optional callback for the remove action button.
  final VoidCallback? onRemove;

  /// Optional callback for the crop/edit action button.
  final VoidCallback? onCrop;

  /// Whether to show a compact KB/MB file-size pill at the bottom-left.
  final bool showSizeBadge;

  /// Creates a [SmartPickedImagePreview].
  const SmartPickedImagePreview({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.isCircular = false,
    this.onRemove,
    this.onCrop,
    this.showSizeBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final Widget imageWidget = _buildImage();
    final Widget clipped = isCircular
        ? ClipOval(child: imageWidget)
        : ClipRRect(borderRadius: borderRadius, child: imageWidget);

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          clipped,
          if (onRemove != null || onCrop != null)
            Positioned(
              top: 6,
              right: 6,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onCrop != null)
                    _ActionIconButton(
                      icon: Icons.crop_rounded,
                      tooltip: 'Crop image',
                      onTap: onCrop!,
                    ),
                  if (onCrop != null && onRemove != null)
                    const SizedBox(width: 6),
                  if (onRemove != null)
                    _ActionIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Remove image',
                      onTap: onRemove!,
                    ),
                ],
              ),
            ),
          if (showSizeBadge && image.sizeInBytes != null)
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _formatSize(image.sizeInBytes!),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    if (image.bytes != null) {
      return Image.memory(
        image.bytes!,
        width: width,
        height: height,
        fit: fit,
      );
    }

    final file = image.file;
    if (!kIsWeb && file != null) {
      return Image.file(
        file,
        width: width,
        height: height,
        fit: fit,
      );
    }

    return Image.network(
      image.path,
      width: width,
      height: height,
      fit: fit,
    );
  }

  String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).toStringAsFixed(0)} KB';
  }
}

class _ActionIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _ActionIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.65),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
