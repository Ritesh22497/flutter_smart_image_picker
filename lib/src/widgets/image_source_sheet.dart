import 'package:flutter/material.dart';

import '../config/smart_image_picker_config.dart';
import '../models/smart_image_models.dart';

/// Modal bottom sheet allowing the user to pick between Camera and Gallery.
class SmartImageSourceSheet extends StatelessWidget {
  /// Visual customization options for this sheet.
  final SmartImageSheetStyle style;

  /// Callback invoked when the user chooses a source.
  final ValueChanged<SmartImageSource> onSelect;

  /// Creates a [SmartImageSourceSheet].
  const SmartImageSourceSheet({
    super.key,
    this.style = const SmartImageSheetStyle(),
    required this.onSelect,
  });

  /// Displays the source chooser modal bottom sheet and returns the selected
  /// [SmartImageSource], or `null` if dismissed.
  static Future<SmartImageSource?> show(
    BuildContext context, {
    SmartImageSheetStyle style = const SmartImageSheetStyle(),
  }) {
    final bgColor =
        style.backgroundColor ?? Theme.of(context).colorScheme.surface;
    return showModalBottomSheet<SmartImageSource>(
      context: context,
      backgroundColor: bgColor,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(style.borderRadius),
        ),
      ),
      builder: (sheetContext) {
        void handleSelect(SmartImageSource source) {
          Navigator.of(sheetContext).pop(source);
        }

        if (style.customBuilder != null) {
          return style.customBuilder!(sheetContext, handleSelect);
        }

        return SmartImageSourceSheet(style: style, onSelect: handleSelect);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cameraBg =
        style.cameraBackgroundColor ??
        style.cameraColor.withValues(alpha: isDark ? 0.18 : 0.08);
    final galleryBg =
        style.galleryBackgroundColor ??
        style.galleryColor.withValues(alpha: isDark ? 0.18 : 0.08);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (style.showDragHandle) ...[
              Container(
                width: 45,
                height: 5,
                decoration: BoxDecoration(
                  color: theme.dividerColor.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              const SizedBox(height: 20),
            ],
            Text(
              style.title,
              style:
                  style.titleStyle ??
                  theme.textTheme.titleLarge?.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ) ??
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            if (style.subtitle != null && style.subtitle!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                style.subtitle!,
                textAlign: TextAlign.center,
                style:
                    style.subtitleStyle ??
                    theme.textTheme.bodyMedium?.copyWith(
                      color: theme.textTheme.bodySmall?.color,
                    ),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _SourceOptionCard(
                    label: style.cameraLabel,
                    icon: style.cameraIcon,
                    accentColor: style.cameraColor,
                    backgroundColor: cameraBg,
                    borderRadius: style.cardBorderRadius,
                    labelStyle: style.labelStyle,
                    onTap: () => onSelect(SmartImageSource.camera),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _SourceOptionCard(
                    label: style.galleryLabel,
                    icon: style.galleryIcon,
                    accentColor: style.galleryColor,
                    backgroundColor: galleryBg,
                    borderRadius: style.cardBorderRadius,
                    labelStyle: style.labelStyle,
                    onTap: () => onSelect(SmartImageSource.gallery),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _SourceOptionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color accentColor;
  final Color backgroundColor;
  final double borderRadius;
  final TextStyle? labelStyle;
  final VoidCallback onTap;

  const _SourceOptionCard({
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.backgroundColor,
    required this.borderRadius,
    required this.labelStyle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(borderRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: accentColor,
                child: Icon(icon, color: Colors.white),
              ),
              const SizedBox(height: 14),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    labelStyle ?? const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
