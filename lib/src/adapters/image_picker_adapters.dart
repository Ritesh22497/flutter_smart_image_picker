import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../config/smart_image_picker_config.dart';
import '../models/smart_image_models.dart';

/// Prefix applied to temporary compressed files written by [DeviceImageCompressAdapter].
const String smartImageTempFilePrefix = 'smart_picker_';

/// Adapter interface for selecting single or multiple images from a source.
abstract interface class ImageSourceAdapter {
  /// Picks a single image from [source].
  Future<XFile?> pickImage({
    required ImageSource source,
    int? imageQuality,
    double? maxWidth,
    double? maxHeight,
  });

  /// Picks multiple images from the gallery.
  Future<List<XFile>> pickMultiImage({
    int? imageQuality,
    double? maxWidth,
    double? maxHeight,
    int? limit,
  });
}

/// Adapter interface for cropping an image at [sourcePath].
abstract interface class ImageCropAdapter {
  /// Opens a crop UI for [sourcePath] and returns the cropped path, or `null`
  /// if cancelled.
  Future<String?> cropImage({
    required String sourcePath,
    required SmartImagePickerConfig config,
    BuildContext? context,
  });
}

/// Adapter interface for compressing and resizing images.
abstract interface class ImageCompressAdapter {
  /// Compresses and resizes [input] according to [config].
  ///
  /// Returns an [XFile] pointing to the compressed output, or `null` if
  /// compression could not be performed.
  Future<XFile?> compress({
    required XFile input,
    required SmartImagePickerConfig config,
  });

  /// Deletes previously generated temporary files created by this package.
  Future<int> clearTempFiles();
}

/// Default [ImageSourceAdapter] backed by `image_picker`.
class DeviceImageSourceAdapter implements ImageSourceAdapter {
  final ImagePicker _picker;

  /// Creates a [DeviceImageSourceAdapter].
  DeviceImageSourceAdapter({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    int? imageQuality,
    double? maxWidth,
    double? maxHeight,
  }) {
    return _picker.pickImage(
      source: source,
      imageQuality: imageQuality,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
  }

  @override
  Future<List<XFile>> pickMultiImage({
    int? imageQuality,
    double? maxWidth,
    double? maxHeight,
    int? limit,
  }) {
    return _picker.pickMultiImage(
      imageQuality: imageQuality,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      limit: limit,
    );
  }
}

/// Default [ImageCropAdapter] backed by `image_cropper`.
class DeviceImageCropAdapter implements ImageCropAdapter {
  final ImageCropper _cropper;

  /// Creates a [DeviceImageCropAdapter].
  DeviceImageCropAdapter({ImageCropper? cropper})
    : _cropper = cropper ?? ImageCropper();

  @override
  Future<String?> cropImage({
    required String sourcePath,
    required SmartImagePickerConfig config,
    BuildContext? context,
  }) async {
    final ratio = config.resolvedAspectRatio;
    final CropAspectRatio? finalAspectRatio =
        ratio != null
            ? CropAspectRatio(ratioX: ratio.ratioX, ratioY: ratio.ratioY)
            : null;

    final style = config.cropperStyle;
    final lockAspectRatio = style.lockAspectRatio ?? (finalAspectRatio != null);
    final cropStyle =
        config.cropShape == ImageCropShape.circle
            ? CropStyle.circle
            : CropStyle.rectangle;

    final compressFormat =
        config.outputFormat == SmartImageFormat.png
            ? ImageCompressFormat.png
            : ImageCompressFormat.jpg;

    final uiSettings = <PlatformUiSettings>[
      AndroidUiSettings(
        toolbarTitle: style.toolbarTitle,
        toolbarColor: style.toolbarColor,
        toolbarWidgetColor: style.toolbarWidgetColor,
        statusBarLight: style.statusBarLight,
        activeControlsWidgetColor: style.activeControlsWidgetColor,
        backgroundColor: style.backgroundColor,
        cropGridColor: style.cropGridColor,
        dimmedLayerColor: style.dimmedLayerColor,
        hideBottomControls: style.hideBottomControls,
        showCropGrid: style.showCropGrid,
        cropStyle: cropStyle,
        lockAspectRatio: lockAspectRatio,
      ),
      IOSUiSettings(
        title: style.toolbarTitle,
        cropStyle: cropStyle,
        aspectRatioLockEnabled: lockAspectRatio,
      ),
      if (context != null && kIsWeb) WebUiSettings(context: context),
    ];

    final cropped = await _cropper.cropImage(
      sourcePath: sourcePath,
      // Keep full quality during crop; final compression runs right after.
      compressQuality: 100,
      compressFormat: compressFormat,
      aspectRatio: finalAspectRatio,
      uiSettings: uiSettings,
    );
    return cropped?.path;
  }
}

/// Default [ImageCompressAdapter] backed by `flutter_image_compress` and `path_provider`.
class DeviceImageCompressAdapter implements ImageCompressAdapter {
  final Future<Directory> Function() _tempDirProvider;
  int _counter = 0;

  /// Creates a [DeviceImageCompressAdapter].
  DeviceImageCompressAdapter({Future<Directory> Function()? tempDirProvider})
    : _tempDirProvider = tempDirProvider ?? getTemporaryDirectory;

  @override
  Future<XFile?> compress({
    required XFile input,
    required SmartImagePickerConfig config,
  }) async {
    final format = _toCompressFormat(config.outputFormat);

    if (kIsWeb) {
      final rawBytes = await input.readAsBytes();
      final compressedBytes = await FlutterImageCompress.compressWithList(
        rawBytes,
        minWidth: config.maxWidth,
        minHeight: config.maxHeight,
        quality: config.compressQuality,
        format: format,
        keepExif: config.keepExif,
      );
      return XFile.fromData(
        compressedBytes,
        name: _replaceExtension(input.name, config.outputFormat.extension),
        mimeType: config.outputFormat.mimeType,
      );
    }

    final dir = await _tempDirProvider();
    _counter++;
    final targetPath =
        '${dir.path}/$smartImageTempFilePrefix'
        '${DateTime.now().millisecondsSinceEpoch}_$_counter.'
        '${config.outputFormat.extension}';

    final result = await FlutterImageCompress.compressAndGetFile(
      input.path,
      targetPath,
      quality: config.compressQuality,
      minWidth: config.maxWidth,
      minHeight: config.maxHeight,
      format: format,
      keepExif: config.keepExif,
    );
    return result;
  }

  @override
  Future<int> clearTempFiles() async {
    if (kIsWeb) return 0;
    final dir = await _tempDirProvider();
    if (!await dir.exists()) return 0;

    var deleted = 0;
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File) {
        final fileName = entity.uri.pathSegments.last;
        if (fileName.startsWith(smartImageTempFilePrefix)) {
          try {
            await entity.delete();
            deleted++;
          } catch (_) {
            // Ignore files locked by the OS.
          }
        }
      }
    }
    return deleted;
  }

  CompressFormat _toCompressFormat(SmartImageFormat format) {
    switch (format) {
      case SmartImageFormat.jpg:
        return CompressFormat.jpeg;
      case SmartImageFormat.png:
        return CompressFormat.png;
      case SmartImageFormat.webp:
        return CompressFormat.webp;
    }
  }

  String _replaceExtension(String name, String ext) {
    final dotIndex = name.lastIndexOf('.');
    if (dotIndex <= 0) return '$name.$ext';
    return '${name.substring(0, dotIndex)}.$ext';
  }
}
