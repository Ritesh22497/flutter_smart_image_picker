import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'adapters/image_picker_adapters.dart';
import 'config/smart_image_picker_config.dart';
import 'models/smart_image_models.dart';
import 'widgets/image_source_sheet.dart';

/// All-in-one image picker pipeline supporting camera/gallery selection,
/// aspect-ratio/shape cropping, compression, resizing, size validation,
/// multi-image selection, and Base64 data URI conversion.
class SmartImagePicker {
  /// Default configuration applied when per-call overrides are omitted.
  final SmartImagePickerConfig defaultConfig;

  final ImageSourceAdapter _sourceAdapter;
  final ImageCropAdapter _cropAdapter;
  final ImageCompressAdapter _compressAdapter;

  /// Creates a [SmartImagePicker] instance with optional configuration and
  /// injectable adapters (useful for custom backends or unit testing).
  SmartImagePicker({
    this.defaultConfig = const SmartImagePickerConfig(),
    ImageSourceAdapter? sourceAdapter,
    ImageCropAdapter? cropAdapter,
    ImageCompressAdapter? compressAdapter,
  }) : _sourceAdapter = sourceAdapter ?? DeviceImageSourceAdapter(),
       _cropAdapter = cropAdapter ?? DeviceImageCropAdapter(),
       _compressAdapter = compressAdapter ?? DeviceImageCompressAdapter();

  static final SmartImagePicker _shared = SmartImagePicker();

  /// Picks, optionally crops, compresses, and validates a single image.
  ///
  /// When [source] is [SmartImageSource.ask] (default), a customizable bottom
  /// sheet lets the user choose between Camera and Gallery.
  Future<SmartPickedImage?> pickImage(
    BuildContext context, {
    SmartImageSource source = SmartImageSource.ask,
    SmartImagePickerConfig? config,
  }) async {
    final effectiveConfig = config ?? defaultConfig;

    SmartImageSource? resolvedSource = source;
    if (resolvedSource == SmartImageSource.ask) {
      resolvedSource = await SmartImageSourceSheet.show(
        context,
        style: effectiveConfig.sheetStyle,
      );
      if (resolvedSource == null) return null;
    }

    if (effectiveConfig.onRequestPermission != null) {
      if (!context.mounted) return null;
      final granted = await effectiveConfig.onRequestPermission!(
        context,
        resolvedSource,
      );
      if (!granted) {
        _emitError(
          effectiveConfig,
          const SmartImagePickerException(
            SmartImageErrorCode.permissionDenied,
            'Permission was denied for the selected image source.',
          ),
        );
        return null;
      }
    }

    final XFile? picked;
    try {
      picked = await _sourceAdapter.pickImage(
        source:
            resolvedSource == SmartImageSource.camera
                ? ImageSource.camera
                : ImageSource.gallery,
        imageQuality: effectiveConfig.initialPickQuality,
      );
    } catch (e) {
      _emitError(
        effectiveConfig,
        SmartImagePickerException(
          SmartImageErrorCode.pickFailed,
          'Failed to pick image: $e',
          cause: e,
        ),
      );
      return null;
    }

    if (picked == null) return null;

    XFile workingFile = picked;
    var wasCropped = false;

    if (effectiveConfig.enableCrop) {
      try {
        final croppedPath = await _cropAdapter.cropImage(
          sourcePath: picked.path,
          config: effectiveConfig,
          context: context.mounted ? context : null,
        );
        if (croppedPath == null) return null;
        workingFile = XFile(croppedPath, name: picked.name);
        wasCropped = true;
      } catch (e) {
        _emitError(
          effectiveConfig,
          SmartImagePickerException(
            SmartImageErrorCode.cropFailed,
            'Failed to crop image: $e',
            cause: e,
          ),
        );
        return null;
      }
    }

    return _finalizeImage(
      workingFile,
      config: effectiveConfig,
      wasCropped: wasCropped,
    );
  }

  /// Picks multiple images from the gallery and compresses/resizes each one.
  ///
  /// Handles `limit <= 0` safely (returns empty list) and `limit == 1` via
  /// single-image pick so platforms enforcing `limit >= 2` on `pickMultiImage`
  /// do not throw.
  Future<List<SmartPickedImage>> pickMultipleImages({
    BuildContext? context,
    int? limit,
    SmartImagePickerConfig? config,
  }) async {
    final effectiveConfig = config ?? defaultConfig;
    if (limit != null && limit <= 0) return const [];

    if (effectiveConfig.onRequestPermission != null && context != null) {
      final granted = await effectiveConfig.onRequestPermission!(
        context,
        SmartImageSource.gallery,
      );
      if (!granted) {
        _emitError(
          effectiveConfig,
          const SmartImagePickerException(
            SmartImageErrorCode.permissionDenied,
            'Gallery permission was denied.',
          ),
        );
        return const [];
      }
    }

    final List<XFile> pickedFiles;
    try {
      if (limit == 1) {
        final single = await _sourceAdapter.pickImage(
          source: ImageSource.gallery,
          imageQuality: effectiveConfig.compressQuality,
        );
        pickedFiles = single != null ? [single] : const [];
      } else {
        final multi = await _sourceAdapter.pickMultiImage(
          imageQuality: effectiveConfig.compressQuality,
          limit: limit,
        );
        pickedFiles =
            limit != null && multi.length > limit
                ? multi.take(limit).toList()
                : multi;
      }
    } catch (e) {
      _emitError(
        effectiveConfig,
        SmartImagePickerException(
          SmartImageErrorCode.pickFailed,
          'Failed to pick multiple images: $e',
          cause: e,
        ),
      );
      return const [];
    }

    if (pickedFiles.isEmpty) return const [];

    final results = <SmartPickedImage>[];
    for (final picked in pickedFiles) {
      final processed = await _finalizeImage(
        picked,
        config: effectiveConfig,
        wasCropped: false,
      );
      if (processed != null) {
        results.add(processed);
      }
    }
    return results;
  }

  /// Picks an image and returns it encoded as a Base64 string (or `data:` URI
  /// when [asDataUri] is `true`).
  ///
  /// Ideal for rich-text HTML editors and thumbnail API payloads.
  Future<String?> pickImageAsBase64(
    BuildContext context, {
    SmartImageSource source = SmartImageSource.ask,
    bool asDataUri = true,
    SmartImagePickerConfig? config,
  }) async {
    final effectiveConfig = (config ?? defaultConfig).copyWith(
      includeBytes: true,
    );
    final result = await pickImage(
      context,
      source: source,
      config: effectiveConfig,
    );
    if (result == null) return null;
    return asDataUri ? result.toDataUri() : result.toBase64();
  }

  /// Crops and compresses an already-selected image at [sourcePath].
  Future<SmartPickedImage?> cropImage(
    String sourcePath, {
    BuildContext? context,
    SmartImagePickerConfig? config,
  }) async {
    final effectiveConfig = config ?? defaultConfig;
    try {
      final croppedPath = await _cropAdapter.cropImage(
        sourcePath: sourcePath,
        config: effectiveConfig,
        context: context,
      );
      if (croppedPath == null) return null;
      return _finalizeImage(
        XFile(croppedPath),
        config: effectiveConfig,
        wasCropped: true,
      );
    } catch (e) {
      _emitError(
        effectiveConfig,
        SmartImagePickerException(
          SmartImageErrorCode.cropFailed,
          'Failed to crop image: $e',
          cause: e,
        ),
      );
      return null;
    }
  }

  /// Compresses and resizes an [XFile] without opening any picker or crop UI.
  Future<SmartPickedImage?> compressXFile(
    XFile input, {
    SmartImagePickerConfig? config,
  }) {
    final effectiveConfig = (config ?? defaultConfig).copyWith(
      enableCompress: true,
    );
    return _finalizeImage(input, config: effectiveConfig, wasCropped: false);
  }

  /// Compresses and resizes a `dart:io` [File] and returns the output [File].
  Future<File?> compressFile(
    File file, {
    SmartImagePickerConfig? config,
  }) async {
    if (kIsWeb) return null;
    final processed = await compressXFile(XFile(file.path), config: config);
    return processed?.file;
  }

  /// Deletes temporary compressed files created by this package and returns the
  /// number of removed files.
  Future<int> clearTempFiles() => _compressAdapter.clearTempFiles();

  Future<SmartPickedImage?> _finalizeImage(
    XFile input, {
    required SmartImagePickerConfig config,
    required bool wasCropped,
  }) async {
    var output = input;
    var wasCompressed = false;

    if (config.enableCompress) {
      try {
        final compressed = await _compressAdapter.compress(
          input: input,
          config: config,
        );
        if (compressed != null) {
          output = compressed;
          wasCompressed = true;
        }
      } catch (e) {
        _emitError(
          config,
          SmartImagePickerException(
            SmartImageErrorCode.compressionFailed,
            'Image compression failed: $e',
            cause: e,
          ),
        );
      }
    }

    Uint8List? loadedBytes;
    int? sizeInBytes;

    if (config.includeBytes || config.maxFileSizeBytes != null || kIsWeb) {
      loadedBytes = await output.readAsBytes();
      sizeInBytes = loadedBytes.length;
    } else {
      try {
        sizeInBytes = await output.length();
      } catch (_) {
        // Ignore if platform XFile does not support length().
      }
    }

    if (config.maxFileSizeBytes != null &&
        sizeInBytes != null &&
        sizeInBytes > config.maxFileSizeBytes!) {
      _emitError(
        config,
        SmartImagePickerException(
          SmartImageErrorCode.fileTooLarge,
          'Image size ($sizeInBytes bytes) exceeds limit '
          '(${config.maxFileSizeBytes} bytes).',
        ),
      );
      return null;
    }

    final mimeType = output.mimeType ?? config.outputFormat.mimeType;
    final name =
        output.name.isNotEmpty
            ? output.name
            : 'image.${config.outputFormat.extension}';

    return SmartPickedImage(
      xFile: output,
      path: output.path,
      name: name,
      mimeType: mimeType,
      sizeInBytes: sizeInBytes,
      bytes: config.includeBytes ? loadedBytes : null,
      wasCropped: wasCropped,
      wasCompressed: wasCompressed,
    );
  }

  void _emitError(
    SmartImagePickerConfig config,
    SmartImagePickerException error,
  ) {
    debugPrint('SmartImagePicker: $error');
    config.onError?.call(error);
  }

  // ===========================================================================
  // Static Convenience API (Drop-in compatible with TEN's CustomImagePicker)
  // ===========================================================================

  /// Picks, crops, compresses, and resizes a single image, returning a [File]
  /// on mobile/desktop platforms (or `null` if cancelled or on Web).
  static Future<File?> pickAndProcessImage(
    BuildContext context, {
    ImageCropShape cropShape = ImageCropShape.rectangle,
    double? aspectRatioX,
    double? aspectRatioY,
    int maxWidth = 1080,
    int maxHeight = 1080,
    int compressQuality = 80,
    SmartImageSource source = SmartImageSource.ask,
    SmartImageSheetStyle sheetStyle = const SmartImageSheetStyle(),
    SmartImageCropperStyle cropperStyle = const SmartImageCropperStyle(),
  }) async {
    if (kIsWeb) {
      debugPrint(
        'SmartImagePicker.pickAndProcessImage returns null on Web because '
        'dart:io File is unsupported; use SmartImagePicker().pickImage instead.',
      );
      return null;
    }

    final ratio =
        (aspectRatioX != null && aspectRatioY != null)
            ? SmartImageAspectRatio(ratioX: aspectRatioX, ratioY: aspectRatioY)
            : null;

    final result = await _shared.pickImage(
      context,
      source: source,
      config: SmartImagePickerConfig(
        cropShape: cropShape,
        aspectRatio: ratio,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        compressQuality: compressQuality,
        sheetStyle: sheetStyle,
        cropperStyle: cropperStyle,
      ),
    );

    return result?.file;
  }

  /// Picks multiple images from the gallery and returns compressed [File]s.
  static Future<List<File>> pickMultipleFiles({
    int compressQuality = 80,
    int maxWidth = 1080,
    int maxHeight = 1080,
    int? limit,
  }) async {
    if (kIsWeb) {
      debugPrint(
        'SmartImagePicker.pickMultipleFiles returns [] on Web because '
        'dart:io File is unsupported; use SmartImagePicker().pickMultipleImages instead.',
      );
      return const [];
    }

    final results = await _shared.pickMultipleImages(
      limit: limit,
      config: SmartImagePickerConfig(
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        compressQuality: compressQuality,
        enableCrop: false,
      ),
    );
    return results.map((e) => e.file).whereType<File>().toList();
  }
}

/// Drop-in compatibility facade matching the original `CustomImagePicker` API
/// from *The Eminent News* (`ten`) so existing call sites can migrate with
/// minimal changes.
class CustomImagePicker {
  CustomImagePicker._();

  /// Picks, crops, compresses, and resizes a single image into a [File].
  static Future<File?> pickAndProcessImage(
    BuildContext context, {
    ImageCropShape cropShape = ImageCropShape.rectangle,
    double? aspectRatioX,
    double? aspectRatioY,
    int maxWidth = 1080,
    int maxHeight = 1080,
    int compressQuality = 80,
  }) {
    return SmartImagePicker.pickAndProcessImage(
      context,
      cropShape: cropShape,
      aspectRatioX: aspectRatioX,
      aspectRatioY: aspectRatioY,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      compressQuality: compressQuality,
    );
  }

  /// Picks multiple images from the gallery and returns compressed [File]s.
  static Future<List<File>> pickMultipleImages({
    int compressQuality = 80,
    int maxWidth = 1080,
    int maxHeight = 1080,
    int? limit,
  }) {
    return SmartImagePicker.pickMultipleFiles(
      compressQuality: compressQuality,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      limit: limit,
    );
  }
}
