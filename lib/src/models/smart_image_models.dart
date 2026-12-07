import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

/// Crop shape options for single-image picking and cropping.
enum ImageCropShape {
  /// Circular crop mask with locked 1:1 aspect ratio.
  circle,

  /// Square crop mask with locked 1:1 aspect ratio.
  square,

  /// Rectangular crop mask with optional custom aspect ratio.
  rectangle,
}

/// Source selection strategy for picking an image.
enum SmartImageSource {
  /// Capture an image using the device camera.
  camera,

  /// Pick an image from the device gallery / photo library.
  gallery,

  /// Prompt the user with a source chooser sheet before picking.
  ask,
}

/// Supported output compression formats.
enum SmartImageFormat {
  /// JPEG format (`.jpg`, `image/jpeg`).
  jpg,

  /// PNG format (`.png`, `image/png`).
  png,

  /// WebP format (`.webp`, `image/webp`).
  webp,
}

/// Extensions on [SmartImageFormat] for file extensions and MIME types.
extension SmartImageFormatX on SmartImageFormat {
  /// File extension without leading dot.
  String get extension {
    switch (this) {
      case SmartImageFormat.jpg:
        return 'jpg';
      case SmartImageFormat.png:
        return 'png';
      case SmartImageFormat.webp:
        return 'webp';
    }
  }

  /// Standard MIME type string.
  String get mimeType {
    switch (this) {
      case SmartImageFormat.jpg:
        return 'image/jpeg';
      case SmartImageFormat.png:
        return 'image/png';
      case SmartImageFormat.webp:
        return 'image/webp';
    }
  }
}

/// Aspect ratio value object with common presets.
@immutable
class SmartImageAspectRatio {
  /// Horizontal ratio component (must be > 0).
  final double ratioX;

  /// Vertical ratio component (must be > 0).
  final double ratioY;

  /// Creates a custom aspect ratio.
  const SmartImageAspectRatio({required this.ratioX, required this.ratioY})
    : assert(ratioX > 0, 'ratioX must be greater than 0'),
      assert(ratioY > 0, 'ratioY must be greater than 0');

  /// 1:1 square aspect ratio (ideal for avatars).
  static const SmartImageAspectRatio square = SmartImageAspectRatio(
    ratioX: 1,
    ratioY: 1,
  );

  /// 16:9 widescreen aspect ratio (ideal for banners, covers, and thumbnails).
  static const SmartImageAspectRatio banner16x9 = SmartImageAspectRatio(
    ratioX: 16,
    ratioY: 9,
  );

  /// 4:3 standard landscape aspect ratio.
  static const SmartImageAspectRatio post4x3 = SmartImageAspectRatio(
    ratioX: 4,
    ratioY: 3,
  );

  /// 4:5 portrait feed aspect ratio.
  static const SmartImageAspectRatio portrait4x5 = SmartImageAspectRatio(
    ratioX: 4,
    ratioY: 5,
  );

  /// 9:16 vertical story / short cover aspect ratio.
  static const SmartImageAspectRatio story9x16 = SmartImageAspectRatio(
    ratioX: 9,
    ratioY: 16,
  );

  /// Computed numeric ratio (`ratioX / ratioY`).
  double get value => ratioX / ratioY;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is SmartImageAspectRatio &&
            other.ratioX == ratioX &&
            other.ratioY == ratioY);
  }

  @override
  int get hashCode => Object.hash(ratioX, ratioY);

  @override
  String toString() => 'SmartImageAspectRatio($ratioX:$ratioY)';
}

/// Error codes emitted by [SmartImagePickerException].
enum SmartImageErrorCode {
  /// Permission callback denied access to camera or gallery.
  permissionDenied,

  /// Picking failed in the underlying platform picker.
  pickFailed,

  /// Cropping failed or threw an unexpected error.
  cropFailed,

  /// Compression failed or threw an unexpected error.
  compressionFailed,

  /// Processed image exceeded [SmartImagePickerConfig.maxFileSizeBytes].
  fileTooLarge,

  /// Operation is unsupported on the current platform.
  unsupportedPlatform,

  /// Generic or unexpected failure.
  unknown,
}

/// Structured exception for image picker, cropper, and compression failures.
class SmartImagePickerException implements Exception {
  /// Machine-readable error category.
  final SmartImageErrorCode code;

  /// Human-readable error message.
  final String message;

  /// Optional underlying cause.
  final Object? cause;

  /// Creates a [SmartImagePickerException].
  const SmartImagePickerException(this.code, this.message, {this.cause});

  @override
  String toString() => 'SmartImagePickerException($code): $message';
}

/// Rich result returned after picking, cropping, and compressing an image.
@immutable
class SmartPickedImage {
  /// Underlying cross-platform [XFile].
  final XFile xFile;

  /// Local file path (or object URL on Web).
  final String path;

  /// Display filename.
  final String name;

  /// MIME type such as `image/jpeg`, `image/png`, or `image/webp`.
  final String mimeType;

  /// Size of the processed image in bytes, if known.
  final int? sizeInBytes;

  /// Cached image bytes when preloaded via `includeBytes: true` or [readBytes].
  final Uint8List? bytes;

  /// Whether the image was cropped during processing.
  final bool wasCropped;

  /// Whether the image was compressed/resized during processing.
  final bool wasCompressed;

  /// Creates a [SmartPickedImage].
  const SmartPickedImage({
    required this.xFile,
    required this.path,
    required this.name,
    required this.mimeType,
    this.sizeInBytes,
    this.bytes,
    this.wasCropped = false,
    this.wasCompressed = false,
  });

  /// Returns a `dart:io` [File] on non-Web platforms, or `null` on Web.
  File? get file => kIsWeb ? null : File(path);

  /// Size in kilobytes when [sizeInBytes] is available.
  double? get sizeInKb => sizeInBytes != null ? sizeInBytes! / 1024 : null;

  /// Size in megabytes when [sizeInBytes] is available.
  double? get sizeInMb =>
      sizeInBytes != null ? sizeInBytes! / (1024 * 1024) : null;

  /// Reads bytes from memory if preloaded, or from [xFile].
  Future<Uint8List> readBytes() async {
    if (bytes != null) return bytes!;
    return xFile.readAsBytes();
  }

  /// Encodes the image bytes as a raw Base64 string.
  Future<String> toBase64() async {
    final data = await readBytes();
    return base64Encode(data);
  }

  /// Encodes the image as a `data:<mimeType>;base64,...` URI string.
  Future<String> toDataUri() async {
    final encoded = await toBase64();
    return 'data:$mimeType;base64,$encoded';
  }

  /// Returns a copy with updated metadata or preloaded bytes.
  SmartPickedImage copyWith({
    XFile? xFile,
    String? path,
    String? name,
    String? mimeType,
    int? sizeInBytes,
    Uint8List? bytes,
    bool? wasCropped,
    bool? wasCompressed,
  }) {
    return SmartPickedImage(
      xFile: xFile ?? this.xFile,
      path: path ?? this.path,
      name: name ?? this.name,
      mimeType: mimeType ?? this.mimeType,
      sizeInBytes: sizeInBytes ?? this.sizeInBytes,
      bytes: bytes ?? this.bytes,
      wasCropped: wasCropped ?? this.wasCropped,
      wasCompressed: wasCompressed ?? this.wasCompressed,
    );
  }
}
