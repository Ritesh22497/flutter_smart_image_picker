import 'package:flutter/material.dart';

import '../models/smart_image_models.dart';

/// Custom builder signature for replacing the default source picker sheet.
typedef SmartImageSourceSheetBuilder = Widget Function(
  BuildContext context,
  void Function(SmartImageSource source) onSelect,
);

/// Visual styling options for the built-in Camera / Gallery bottom sheet.
@immutable
class SmartImageSheetStyle {
  /// Sheet title displayed above the source options.
  final String title;

  /// Optional subtitle displayed below [title].
  final String? subtitle;

  /// Label for the camera option card.
  final String cameraLabel;

  /// Label for the gallery option card.
  final String galleryLabel;

  /// Icon for the camera option.
  final IconData cameraIcon;

  /// Icon for the gallery option.
  final IconData galleryIcon;

  /// Accent color for the camera option.
  final Color cameraColor;

  /// Accent color for the gallery option.
  final Color galleryColor;

  /// Optional card background tint for camera (defaults to a soft tint of [cameraColor]).
  final Color? cameraBackgroundColor;

  /// Optional card background tint for gallery (defaults to a soft tint of [galleryColor]).
  final Color? galleryBackgroundColor;

  /// Sheet background color (defaults to theme surface / white).
  final Color? backgroundColor;

  /// Title text style override.
  final TextStyle? titleStyle;

  /// Subtitle text style override.
  final TextStyle? subtitleStyle;

  /// Option label text style override.
  final TextStyle? labelStyle;

  /// Top corner radius of the modal sheet.
  final double borderRadius;

  /// Corner radius of the option cards.
  final double cardBorderRadius;

  /// Whether to show the top drag handle.
  final bool showDragHandle;

  /// Optional builder to completely replace the default sheet content.
  final SmartImageSourceSheetBuilder? customBuilder;

  /// Creates a [SmartImageSheetStyle].
  const SmartImageSheetStyle({
    this.title = 'Choose Image',
    this.subtitle,
    this.cameraLabel = 'Camera',
    this.galleryLabel = 'Gallery',
    this.cameraIcon = Icons.camera_alt_rounded,
    this.galleryIcon = Icons.photo_library_rounded,
    this.cameraColor = Colors.blue,
    this.galleryColor = Colors.purple,
    this.cameraBackgroundColor,
    this.galleryBackgroundColor,
    this.backgroundColor,
    this.titleStyle,
    this.subtitleStyle,
    this.labelStyle,
    this.borderRadius = 28,
    this.cardBorderRadius = 18,
    this.showDragHandle = true,
    this.customBuilder,
  });

  /// Returns a modified copy of this style.
  SmartImageSheetStyle copyWith({
    String? title,
    String? subtitle,
    String? cameraLabel,
    String? galleryLabel,
    IconData? cameraIcon,
    IconData? galleryIcon,
    Color? cameraColor,
    Color? galleryColor,
    Color? cameraBackgroundColor,
    Color? galleryBackgroundColor,
    Color? backgroundColor,
    TextStyle? titleStyle,
    TextStyle? subtitleStyle,
    TextStyle? labelStyle,
    double? borderRadius,
    double? cardBorderRadius,
    bool? showDragHandle,
    SmartImageSourceSheetBuilder? customBuilder,
  }) {
    return SmartImageSheetStyle(
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      cameraLabel: cameraLabel ?? this.cameraLabel,
      galleryLabel: galleryLabel ?? this.galleryLabel,
      cameraIcon: cameraIcon ?? this.cameraIcon,
      galleryIcon: galleryIcon ?? this.galleryIcon,
      cameraColor: cameraColor ?? this.cameraColor,
      galleryColor: galleryColor ?? this.galleryColor,
      cameraBackgroundColor:
          cameraBackgroundColor ?? this.cameraBackgroundColor,
      galleryBackgroundColor:
          galleryBackgroundColor ?? this.galleryBackgroundColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      titleStyle: titleStyle ?? this.titleStyle,
      subtitleStyle: subtitleStyle ?? this.subtitleStyle,
      labelStyle: labelStyle ?? this.labelStyle,
      borderRadius: borderRadius ?? this.borderRadius,
      cardBorderRadius: cardBorderRadius ?? this.cardBorderRadius,
      showDragHandle: showDragHandle ?? this.showDragHandle,
      customBuilder: customBuilder ?? this.customBuilder,
    );
  }
}

/// Visual and behavioral styling options for the native/web image cropper UI.
@immutable
class SmartImageCropperStyle {
  /// Title shown in the cropper toolbar / dialog.
  final String toolbarTitle;

  /// Android toolbar background color.
  final Color toolbarColor;

  /// Android toolbar text and icon color.
  final Color toolbarWidgetColor;

  /// Whether Android status bar uses dark icons (light background).
  /// Defaults to `false` (light icons for dark toolbars).
  final bool? statusBarLight;

  /// Android active control highlight color.
  final Color activeControlsWidgetColor;

  /// Cropper canvas background color.
  final Color backgroundColor;

  /// Crop grid line color.
  final Color cropGridColor;

  /// Dimmed overlay color outside the crop area.
  final Color dimmedLayerColor;

  /// Whether to hide Android bottom controls.
  final bool hideBottomControls;

  /// Whether to display the crop grid overlay.
  final bool showCropGrid;

  /// Explicit aspect ratio lock override. When `null`, locks automatically if
  /// an aspect ratio is provided or `cropShape` is circle/square.
  final bool? lockAspectRatio;

  /// Creates a [SmartImageCropperStyle].
  const SmartImageCropperStyle({
    this.toolbarTitle = 'Crop Image',
    this.toolbarColor = Colors.black,
    this.toolbarWidgetColor = Colors.white,
    this.statusBarLight = false,
    this.activeControlsWidgetColor = Colors.blue,
    this.backgroundColor = Colors.black,
    this.cropGridColor = Colors.white,
    this.dimmedLayerColor = Colors.black54,
    this.hideBottomControls = false,
    this.showCropGrid = true,
    this.lockAspectRatio,
  });

  /// Returns a modified copy of this cropper style.
  SmartImageCropperStyle copyWith({
    String? toolbarTitle,
    Color? toolbarColor,
    Color? toolbarWidgetColor,
    bool? statusBarLight,
    Color? activeControlsWidgetColor,
    Color? backgroundColor,
    Color? cropGridColor,
    Color? dimmedLayerColor,
    bool? hideBottomControls,
    bool? showCropGrid,
    bool? lockAspectRatio,
  }) {
    return SmartImageCropperStyle(
      toolbarTitle: toolbarTitle ?? this.toolbarTitle,
      toolbarColor: toolbarColor ?? this.toolbarColor,
      toolbarWidgetColor: toolbarWidgetColor ?? this.toolbarWidgetColor,
      statusBarLight: statusBarLight ?? this.statusBarLight,
      activeControlsWidgetColor:
          activeControlsWidgetColor ?? this.activeControlsWidgetColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      cropGridColor: cropGridColor ?? this.cropGridColor,
      dimmedLayerColor: dimmedLayerColor ?? this.dimmedLayerColor,
      hideBottomControls: hideBottomControls ?? this.hideBottomControls,
      showCropGrid: showCropGrid ?? this.showCropGrid,
      lockAspectRatio: lockAspectRatio ?? this.lockAspectRatio,
    );
  }
}

/// Configuration for picking, cropping, compressing, and validating images.
@immutable
class SmartImagePickerConfig {
  /// Target maximum/minimum bounding width for compression and resizing.
  final int maxWidth;

  /// Target maximum/minimum bounding height for compression and resizing.
  final int maxHeight;

  /// Final compression quality from 1 to 100.
  final int compressQuality;

  /// Initial picker quality from 1 to 100 before cropping/compression.
  final int initialPickQuality;

  /// Output file format for compressed images.
  final SmartImageFormat outputFormat;

  /// Optional maximum allowed file size in bytes after processing.
  final int? maxFileSizeBytes;

  /// Whether to open the crop UI after picking a single image.
  final bool enableCrop;

  /// Whether to compress and resize the image after picking/cropping.
  final bool enableCompress;

  /// Whether to preserve EXIF metadata when compressing.
  final bool keepExif;

  /// Whether to preload image bytes onto [SmartPickedImage.bytes].
  final bool includeBytes;

  /// Crop mask shape used when [enableCrop] is `true`.
  final ImageCropShape cropShape;

  /// Optional aspect ratio constraint for cropping.
  final SmartImageAspectRatio? aspectRatio;

  /// Bottom sheet visual customization.
  final SmartImageSheetStyle sheetStyle;

  /// Cropper UI customization.
  final SmartImageCropperStyle cropperStyle;

  /// Optional permission hook invoked before opening camera or gallery.
  ///
  /// Return `true` to proceed or `false` to abort cleanly with
  /// [SmartImageErrorCode.permissionDenied].
  final Future<bool> Function(BuildContext context, SmartImageSource source)?
      onRequestPermission;

  /// Optional error callback triggered whenever picking, cropping,
  /// compression, or size validation fails.
  final void Function(SmartImagePickerException error)? onError;

  /// Creates a [SmartImagePickerConfig].
  const SmartImagePickerConfig({
    this.maxWidth = 1080,
    this.maxHeight = 1080,
    this.compressQuality = 80,
    this.initialPickQuality = 90,
    this.outputFormat = SmartImageFormat.jpg,
    this.maxFileSizeBytes,
    this.enableCrop = true,
    this.enableCompress = true,
    this.keepExif = true,
    this.includeBytes = false,
    this.cropShape = ImageCropShape.rectangle,
    this.aspectRatio,
    this.sheetStyle = const SmartImageSheetStyle(),
    this.cropperStyle = const SmartImageCropperStyle(),
    this.onRequestPermission,
    this.onError,
  })  : assert(maxWidth > 0, 'maxWidth must be greater than 0'),
        assert(maxHeight > 0, 'maxHeight must be greater than 0'),
        assert(
          compressQuality >= 1 && compressQuality <= 100,
          'compressQuality must be between 1 and 100',
        ),
        assert(
          initialPickQuality >= 1 && initialPickQuality <= 100,
          'initialPickQuality must be between 1 and 100',
        );

  /// Preset for circular profile avatars (1:1, 512x512, quality 85).
  factory SmartImagePickerConfig.avatar({
    int maxSize = 512,
    int compressQuality = 85,
    SmartImageSheetStyle sheetStyle = const SmartImageSheetStyle(
      title: 'Choose Profile Photo',
    ),
    SmartImageCropperStyle cropperStyle = const SmartImageCropperStyle(
      toolbarTitle: 'Crop Profile Photo',
    ),
    Future<bool> Function(BuildContext context, SmartImageSource source)?
        onRequestPermission,
    void Function(SmartImagePickerException error)? onError,
  }) {
    return SmartImagePickerConfig(
      maxWidth: maxSize,
      maxHeight: maxSize,
      compressQuality: compressQuality,
      cropShape: ImageCropShape.circle,
      aspectRatio: SmartImageAspectRatio.square,
      sheetStyle: sheetStyle,
      cropperStyle: cropperStyle,
      onRequestPermission: onRequestPermission,
      onError: onError,
    );
  }

  /// Preset for 16:9 profile/page cover images (1280x720, quality 80).
  factory SmartImagePickerConfig.cover({
    int maxWidth = 1280,
    int maxHeight = 720,
    int compressQuality = 80,
    SmartImageSheetStyle sheetStyle = const SmartImageSheetStyle(
      title: 'Choose Cover Image',
    ),
    SmartImageCropperStyle cropperStyle = const SmartImageCropperStyle(
      toolbarTitle: 'Crop Cover Image',
    ),
    Future<bool> Function(BuildContext context, SmartImageSource source)?
        onRequestPermission,
    void Function(SmartImagePickerException error)? onError,
  }) {
    return SmartImagePickerConfig(
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      compressQuality: compressQuality,
      cropShape: ImageCropShape.rectangle,
      aspectRatio: SmartImageAspectRatio.banner16x9,
      sheetStyle: sheetStyle,
      cropperStyle: cropperStyle,
      onRequestPermission: onRequestPermission,
      onError: onError,
    );
  }

  /// Preset for 16:9 news/article banner images (1080x1080 bounds, quality 80).
  factory SmartImagePickerConfig.newsBanner({
    int maxWidth = 1080,
    int maxHeight = 1080,
    int compressQuality = 80,
    SmartImageSheetStyle sheetStyle = const SmartImageSheetStyle(),
    SmartImageCropperStyle cropperStyle = const SmartImageCropperStyle(),
    Future<bool> Function(BuildContext context, SmartImageSource source)?
        onRequestPermission,
    void Function(SmartImagePickerException error)? onError,
  }) {
    return SmartImagePickerConfig(
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      compressQuality: compressQuality,
      cropShape: ImageCropShape.rectangle,
      aspectRatio: SmartImageAspectRatio.banner16x9,
      sheetStyle: sheetStyle,
      cropperStyle: cropperStyle,
      onRequestPermission: onRequestPermission,
      onError: onError,
    );
  }

  /// Preset for thumbnails & rich-editor inline images (no forced crop,
  /// compressed to 1080x1080 with bytes preloaded for Base64/upload).
  factory SmartImagePickerConfig.thumbnail({
    int maxWidth = 1080,
    int maxHeight = 1080,
    int compressQuality = 80,
    bool enableCrop = false,
    bool includeBytes = true,
    SmartImageSheetStyle sheetStyle = const SmartImageSheetStyle(),
    SmartImageCropperStyle cropperStyle = const SmartImageCropperStyle(),
    Future<bool> Function(BuildContext context, SmartImageSource source)?
        onRequestPermission,
    void Function(SmartImagePickerException error)? onError,
  }) {
    return SmartImagePickerConfig(
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      compressQuality: compressQuality,
      enableCrop: enableCrop,
      includeBytes: includeBytes,
      sheetStyle: sheetStyle,
      cropperStyle: cropperStyle,
      onRequestPermission: onRequestPermission,
      onError: onError,
    );
  }

  /// Resolves the effective crop aspect ratio based on [cropShape] and [aspectRatio].
  SmartImageAspectRatio? get resolvedAspectRatio {
    if (cropShape == ImageCropShape.circle ||
        cropShape == ImageCropShape.square) {
      return SmartImageAspectRatio.square;
    }
    return aspectRatio;
  }

  /// Returns a modified copy of this configuration.
  SmartImagePickerConfig copyWith({
    int? maxWidth,
    int? maxHeight,
    int? compressQuality,
    int? initialPickQuality,
    SmartImageFormat? outputFormat,
    int? maxFileSizeBytes,
    bool? enableCrop,
    bool? enableCompress,
    bool? keepExif,
    bool? includeBytes,
    ImageCropShape? cropShape,
    SmartImageAspectRatio? aspectRatio,
    SmartImageSheetStyle? sheetStyle,
    SmartImageCropperStyle? cropperStyle,
    Future<bool> Function(BuildContext context, SmartImageSource source)?
        onRequestPermission,
    void Function(SmartImagePickerException error)? onError,
  }) {
    return SmartImagePickerConfig(
      maxWidth: maxWidth ?? this.maxWidth,
      maxHeight: maxHeight ?? this.maxHeight,
      compressQuality: compressQuality ?? this.compressQuality,
      initialPickQuality: initialPickQuality ?? this.initialPickQuality,
      outputFormat: outputFormat ?? this.outputFormat,
      maxFileSizeBytes: maxFileSizeBytes ?? this.maxFileSizeBytes,
      enableCrop: enableCrop ?? this.enableCrop,
      enableCompress: enableCompress ?? this.enableCompress,
      keepExif: keepExif ?? this.keepExif,
      includeBytes: includeBytes ?? this.includeBytes,
      cropShape: cropShape ?? this.cropShape,
      aspectRatio: aspectRatio ?? this.aspectRatio,
      sheetStyle: sheetStyle ?? this.sheetStyle,
      cropperStyle: cropperStyle ?? this.cropperStyle,
      onRequestPermission: onRequestPermission ?? this.onRequestPermission,
      onError: onError ?? this.onError,
    );
  }
}
