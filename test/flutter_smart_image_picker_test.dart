import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_smart_image_picker/flutter_smart_image_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

// 1x1 transparent PNG bytes for valid Image.memory rendering in widget tests.
final Uint8List _kSamplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class FakeImageSourceAdapter implements ImageSourceAdapter {
  XFile? nextSingle;
  List<XFile> nextMulti = const [];
  Object? throwOnPick;

  int pickImageCalls = 0;
  int pickMultiImageCalls = 0;
  ImageSource? lastSource;
  int? lastLimit;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    int? imageQuality,
    double? maxWidth,
    double? maxHeight,
  }) async {
    pickImageCalls++;
    lastSource = source;
    if (throwOnPick != null) throw throwOnPick!;
    return nextSingle;
  }

  @override
  Future<List<XFile>> pickMultiImage({
    int? imageQuality,
    double? maxWidth,
    double? maxHeight,
    int? limit,
  }) async {
    pickMultiImageCalls++;
    lastLimit = limit;
    if (throwOnPick != null) throw throwOnPick!;
    return nextMulti;
  }
}

class FakeImageCropAdapter implements ImageCropAdapter {
  String? nextCroppedPath;
  bool returnNullOnCrop = false;
  int cropCalls = 0;
  SmartImagePickerConfig? lastConfig;

  @override
  Future<String?> cropImage({
    required String sourcePath,
    required SmartImagePickerConfig config,
    BuildContext? context,
  }) async {
    cropCalls++;
    lastConfig = config;
    if (returnNullOnCrop) return null;
    return nextCroppedPath ?? sourcePath;
  }
}

class FakeImageCompressAdapter implements ImageCompressAdapter {
  XFile? nextCompressed;
  int compressCalls = 0;
  int clearCalls = 0;

  @override
  Future<XFile?> compress({
    required XFile input,
    required SmartImagePickerConfig config,
  }) async {
    compressCalls++;
    return nextCompressed ?? input;
  }

  @override
  Future<int> clearTempFiles() async {
    clearCalls++;
    return 3;
  }
}

void main() {
  group('SmartImagePickerConfig & Models', () {
    test('presets configure expected crop shapes, ratios, and bounds', () {
      final avatar = SmartImagePickerConfig.avatar();
      expect(avatar.cropShape, ImageCropShape.circle);
      expect(avatar.resolvedAspectRatio, SmartImageAspectRatio.square);
      expect(avatar.maxWidth, 512);
      expect(avatar.maxHeight, 512);
      expect(avatar.compressQuality, 85);

      final cover = SmartImagePickerConfig.cover();
      expect(cover.cropShape, ImageCropShape.rectangle);
      expect(cover.resolvedAspectRatio, SmartImageAspectRatio.banner16x9);
      expect(cover.maxWidth, 1280);
      expect(cover.maxHeight, 720);

      final banner = SmartImagePickerConfig.newsBanner();
      expect(banner.resolvedAspectRatio, SmartImageAspectRatio.banner16x9);
      expect(banner.maxWidth, 1080);

      final thumb = SmartImagePickerConfig.thumbnail();
      expect(thumb.enableCrop, isFalse);
      expect(thumb.includeBytes, isTrue);
    });

    test('circle and square cropShape always resolve to 1:1 ratio', () {
      const circleConfig = SmartImagePickerConfig(
        cropShape: ImageCropShape.circle,
        aspectRatio: SmartImageAspectRatio.banner16x9,
      );
      expect(circleConfig.resolvedAspectRatio, SmartImageAspectRatio.square);

      const squareConfig = SmartImagePickerConfig(
        cropShape: ImageCropShape.square,
      );
      expect(squareConfig.resolvedAspectRatio, SmartImageAspectRatio.square);
    });

    test('SmartImageFormat exposes expected extension and MIME type', () {
      expect(SmartImageFormat.jpg.extension, 'jpg');
      expect(SmartImageFormat.jpg.mimeType, 'image/jpeg');
      expect(SmartImageFormat.png.extension, 'png');
      expect(SmartImageFormat.png.mimeType, 'image/png');
      expect(SmartImageFormat.webp.extension, 'webp');
      expect(SmartImageFormat.webp.mimeType, 'image/webp');
    });
  });

  group('SmartImagePicker Service', () {
    late FakeImageSourceAdapter sourceAdapter;
    late FakeImageCropAdapter cropAdapter;
    late FakeImageCompressAdapter compressAdapter;
    late SmartImagePicker picker;

    setUp(() {
      sourceAdapter = FakeImageSourceAdapter();
      cropAdapter = FakeImageCropAdapter();
      compressAdapter = FakeImageCompressAdapter();
      picker = SmartImagePicker(
        sourceAdapter: sourceAdapter,
        cropAdapter: cropAdapter,
        compressAdapter: compressAdapter,
      );
    });

    testWidgets(
      'pickImage with ask opens bottom sheet, crops, and compresses',
      (tester) async {
        final rawFile = XFile.fromData(
          _kSamplePngBytes,
          name: 'raw.png',
          mimeType: 'image/png',
        );
        final compressedFile = XFile.fromData(
          _kSamplePngBytes,
          name: 'final.jpg',
          mimeType: 'image/jpeg',
        );
        sourceAdapter.nextSingle = rawFile;
        cropAdapter.nextCroppedPath = '/tmp/cropped.png';
        compressAdapter.nextCompressed = compressedFile;

        SmartPickedImage? pickedResult;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder:
                  (context) => Scaffold(
                    body: ElevatedButton(
                      onPressed: () async {
                        pickedResult = await picker.pickImage(
                          context,
                          config: SmartImagePickerConfig.avatar().copyWith(
                            includeBytes: true,
                          ),
                        );
                      },
                      child: const Text('Pick'),
                    ),
                  ),
            ),
          ),
        );

        await tester.tap(find.text('Pick'));
        await tester.pumpAndSettle();

        expect(find.text('Choose Profile Photo'), findsOneWidget);
        expect(find.text('Camera'), findsOneWidget);
        expect(find.text('Gallery'), findsOneWidget);

        await tester.tap(find.text('Gallery'));
        await tester.pumpAndSettle();

        expect(sourceAdapter.pickImageCalls, 1);
        expect(sourceAdapter.lastSource, ImageSource.gallery);
        expect(cropAdapter.cropCalls, 1);
        expect(compressAdapter.compressCalls, 1);
        expect(pickedResult, isNotNull);
        expect(pickedResult!.wasCropped, isTrue);
        expect(pickedResult!.wasCompressed, isTrue);
        expect(pickedResult!.bytes, _kSamplePngBytes);
      },
    );

    testWidgets('aborts with permissionDenied when permission hook rejects', (
      tester,
    ) async {
      SmartImagePickerException? capturedError;
      SmartPickedImage? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder:
                (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () async {
                      result = await picker.pickImage(
                        context,
                        source: SmartImageSource.camera,
                        config: SmartImagePickerConfig(
                          onRequestPermission: (_, __) async => false,
                          onError: (err) => capturedError = err,
                        ),
                      );
                    },
                    child: const Text('Pick'),
                  ),
                ),
          ),
        ),
      );

      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();

      expect(result, isNull);
      expect(sourceAdapter.pickImageCalls, 0);
      expect(capturedError?.code, SmartImageErrorCode.permissionDenied);
    });

    testWidgets('returns null when user cancels cropping without compressing', (
      tester,
    ) async {
      sourceAdapter.nextSingle = XFile.fromData(
        _kSamplePngBytes,
        name: 'a.png',
      );
      cropAdapter.returnNullOnCrop = true;

      SmartPickedImage? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder:
                (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () async {
                      result = await picker.pickImage(
                        context,
                        source: SmartImageSource.gallery,
                      );
                    },
                    child: const Text('Pick'),
                  ),
                ),
          ),
        ),
      );

      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();

      expect(result, isNull);
      expect(cropAdapter.cropCalls, 1);
      expect(compressAdapter.compressCalls, 0);
    });

    testWidgets('rejects images exceeding maxFileSizeBytes', (tester) async {
      final largeBytes = Uint8List(500);
      sourceAdapter.nextSingle = XFile.fromData(
        largeBytes,
        name: 'large.jpg',
        mimeType: 'image/jpeg',
      );
      compressAdapter.nextCompressed = sourceAdapter.nextSingle;

      SmartImagePickerException? capturedError;
      SmartPickedImage? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder:
                (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () async {
                      result = await picker.pickImage(
                        context,
                        source: SmartImageSource.gallery,
                        config: SmartImagePickerConfig(
                          enableCrop: false,
                          maxFileSizeBytes: 100,
                          onError: (err) => capturedError = err,
                        ),
                      );
                    },
                    child: const Text('Pick'),
                  ),
                ),
          ),
        ),
      );

      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();

      expect(result, isNull);
      expect(capturedError?.code, SmartImageErrorCode.fileTooLarge);
    });

    test(
      'pickMultipleImages handles limit <= 0, limit == 1, and limit >= 2',
      () async {
        expect(await picker.pickMultipleImages(limit: 0), isEmpty);
        expect(await picker.pickMultipleImages(limit: -3), isEmpty);
        expect(sourceAdapter.pickImageCalls, 0);
        expect(sourceAdapter.pickMultiImageCalls, 0);

        // limit == 1 uses single pickImage safely
        sourceAdapter.nextSingle = XFile.fromData(
          _kSamplePngBytes,
          name: 'one.jpg',
        );
        final oneResult = await picker.pickMultipleImages(limit: 1);
        expect(oneResult, hasLength(1));
        expect(sourceAdapter.pickImageCalls, 1);
        expect(sourceAdapter.pickMultiImageCalls, 0);

        // limit == 2 enforces cap even if platform returns more
        sourceAdapter.nextMulti = [
          XFile.fromData(_kSamplePngBytes, name: '1.jpg'),
          XFile.fromData(_kSamplePngBytes, name: '2.jpg'),
          XFile.fromData(_kSamplePngBytes, name: '3.jpg'),
        ];
        final multiResult = await picker.pickMultipleImages(limit: 2);
        expect(multiResult, hasLength(2));
        expect(sourceAdapter.pickMultiImageCalls, 1);
        expect(sourceAdapter.lastLimit, 2);
        expect(compressAdapter.compressCalls, 3);
      },
    );

    testWidgets('pickImageAsBase64 returns data URI and raw base64', (
      tester,
    ) async {
      sourceAdapter.nextSingle = XFile.fromData(
        _kSamplePngBytes,
        name: 'thumb.jpg',
        mimeType: 'image/jpeg',
      );
      compressAdapter.nextCompressed = sourceAdapter.nextSingle;

      String? dataUri;
      String? rawBase64;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder:
                (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () async {
                      dataUri = await picker.pickImageAsBase64(
                        context,
                        source: SmartImageSource.gallery,
                        config: SmartImagePickerConfig.thumbnail(),
                      );
                      rawBase64 = await picker.pickImageAsBase64(
                        context,
                        source: SmartImageSource.gallery,
                        asDataUri: false,
                        config: SmartImagePickerConfig.thumbnail(),
                      );
                    },
                    child: const Text('Base64'),
                  ),
                ),
          ),
        ),
      );

      await tester.tap(find.text('Base64'));
      await tester.pumpAndSettle();

      final expectedBase64 = base64Encode(_kSamplePngBytes);
      expect(dataUri, 'data:image/jpeg;base64,$expectedBase64');
      expect(rawBase64, expectedBase64);
    });

    test('clearTempFiles delegates to compress adapter', () async {
      expect(await picker.clearTempFiles(), 3);
      expect(compressAdapter.clearCalls, 1);
    });
  });

  group('DeviceImageCompressAdapter cleanup & Widgets', () {
    test('clearTempFiles deletes only smart_picker_ prefixed files', () async {
      final tempDir = await Directory.systemTemp.createTemp(
        'smart_picker_test_',
      );
      try {
        final managed1 = File(
          '${tempDir.path}/${smartImageTempFilePrefix}1.jpg',
        )..writeAsBytesSync([1, 2, 3]);
        final managed2 = File(
          '${tempDir.path}/${smartImageTempFilePrefix}2.webp',
        )..writeAsBytesSync([4, 5, 6]);
        final unrelated = File('${tempDir.path}/keep_me.jpg')
          ..writeAsBytesSync([7, 8, 9]);

        final adapter = DeviceImageCompressAdapter(
          tempDirProvider: () async => tempDir,
        );
        final deleted = await adapter.clearTempFiles();

        expect(deleted, 2);
        expect(managed1.existsSync(), isFalse);
        expect(managed2.existsSync(), isFalse);
        expect(unrelated.existsSync(), isTrue);
      } finally {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      }
    });

    testWidgets('SmartPickedImagePreview renders bytes, badge, and actions', (
      tester,
    ) async {
      var removed = false;
      var cropped = false;
      final image = SmartPickedImage(
        xFile: XFile.fromData(_kSamplePngBytes, name: 'sample.png'),
        path: 'sample.png',
        name: 'sample.png',
        mimeType: 'image/png',
        sizeInBytes: 2048,
        bytes: _kSamplePngBytes,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SmartPickedImagePreview(
              image: image,
              width: 120,
              height: 120,
              showSizeBadge: true,
              onRemove: () => removed = true,
              onCrop: () => cropped = true,
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsOneWidget);
      expect(find.text('2 KB'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.crop_rounded));
      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(cropped, isTrue);
      expect(removed, isTrue);
    });

    testWidgets('SmartImageSourceSheet supports customBuilder', (tester) async {
      SmartImageSource? chosen;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder:
                (context) => Scaffold(
                  body: ElevatedButton(
                    onPressed: () async {
                      chosen = await SmartImageSourceSheet.show(
                        context,
                        style: SmartImageSheetStyle(
                          customBuilder:
                              (_, onSelect) => ElevatedButton(
                                onPressed:
                                    () => onSelect(SmartImageSource.camera),
                                child: const Text('Custom Camera Trigger'),
                              ),
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Custom Camera Trigger'));
      await tester.pumpAndSettle();

      expect(chosen, SmartImageSource.camera);
    });
  });
}
