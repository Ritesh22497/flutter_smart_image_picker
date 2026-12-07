# flutter_smart_image_picker

[![pub package](https://img.shields.io/pub/v/flutter_smart_image_picker.svg)](https://pub.dev/packages/flutter_smart_image_picker)

**pub.dev:** https://pub.dev/packages/flutter_smart_image_picker

A customizable, production-ready Flutter package for smart image picking, cropping, compression, resizing, multi-image selection, and Base64 conversion — extracted as a reusable module from *The Eminent News* (`ten`).

## Features

- **Camera / Gallery Bottom Sheet (`SmartImageSourceSheet`)**: Ready-to-use, theme-aware source chooser with customizable labels, icons, colors, border radii, or a full `customBuilder`.
- **Shape & Aspect-Ratio Cropping**: Supports `ImageCropShape.circle`, `ImageCropShape.square` (automatic locked 1:1 ratio), and `ImageCropShape.rectangle` with presets (`SmartImageAspectRatio.banner16x9`, `post4x3`, `portrait4x5`, `story9x16`, or custom ratios).
- **Compression & Resizing**: Built-in compression via `flutter_image_compress` supporting `jpg`, `png`, and `webp`, EXIF preservation, and `clearTempFiles()` cleanup.
- **Ready-Made Presets**:
  - `SmartImagePickerConfig.avatar()` — 1:1 circular crop, 512x512, quality 85
  - `SmartImagePickerConfig.cover()` — 16:9 crop, 1280x720, quality 80
  - `SmartImagePickerConfig.newsBanner()` — 16:9 crop, 1080x1080, quality 80
  - `SmartImagePickerConfig.thumbnail()` — compressed thumbnail with bytes preloaded for Base64/upload
- **Safe Multi-Image Selection**: Handles `limit <= 0`, `limit == 1` (avoids `image_picker` `limit >= 2` crash), and `limit >= 2` with automatic per-image compression.
- **Base64 & Data URI Export**: `pickImageAsBase64()` and `SmartPickedImage.toDataUri()` for rich HTML editors and API payloads.
- **Validation & Hooks**: `maxFileSizeBytes` validation, pluggable `onRequestPermission` hook, structured `onError` callbacks, and `SmartPickedImagePreview` widget.
- **Drop-in `CustomImagePicker` Facade**: Compatible static methods (`pickAndProcessImage`, `pickMultipleImages`) for quick migration from `ten`.

## Installation

Add `flutter_smart_image_picker` from [pub.dev](https://pub.dev/packages/flutter_smart_image_picker):

```yaml
dependencies:
  flutter_smart_image_picker: ^0.1.0
```

Or run:

```bash
flutter pub add flutter_smart_image_picker
```

## Platform Setup

Because this package wraps `image_picker` and `image_cropper`, configure your host app according to those plugins' setup guides:

- **Android (`AndroidManifest.xml`)**: Add `UCropActivity` inside `<application>` for `image_cropper`:
  ```xml
  <activity
      android:name="com.yalantis.ucrop.UCropActivity"
      android:screenOrientation="portrait"
      android:theme="@style/Theme.AppCompat.Light.NoActionBar" />
  ```
- **iOS (`Info.plist`)**: Add `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription`.

## Quick Start

```dart
import 'package:flutter_smart_image_picker/flutter_smart_image_picker.dart';

final picker = SmartImagePicker();

// 1. Profile avatar (circle 1:1, 512x512)
final avatar = await picker.pickImage(
  context,
  config: SmartImagePickerConfig.avatar(),
);

// 2. Cover / News banner (16:9)
final cover = await picker.pickImage(
  context,
  config: SmartImagePickerConfig.cover(),
);

// 3. Multi-image gallery pick with remaining slot limit
final images = await picker.pickMultipleImages(
  context: context,
  limit: 8,
  config: const SmartImagePickerConfig(compressQuality: 80),
);

// 4. Base64 data URI for rich-text editor or thumbnail upload
final dataUri = await picker.pickImageAsBase64(
  context,
  source: SmartImageSource.gallery,
  config: SmartImagePickerConfig.thumbnail(),
);
```

### Drop-in Compatibility (`CustomImagePicker`)

Existing code written against `CustomImagePicker` from `ten` continues to work:

```dart
final file = await CustomImagePicker.pickAndProcessImage(
  context,
  cropShape: ImageCropShape.circle,
  aspectRatioX: 1,
  aspectRatioY: 1,
  maxWidth: 512,
  maxHeight: 512,
  compressQuality: 85,
);

final files = await CustomImagePicker.pickMultipleImages(
  compressQuality: 80,
  limit: 8,
);
```

See [example/lib/main.dart](example/lib/main.dart) for a complete interactive demo.
