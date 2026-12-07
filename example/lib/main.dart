import 'package:flutter/material.dart';
import 'package:flutter_smart_image_picker/flutter_smart_image_picker.dart';

void main() {
  runApp(const SmartImagePickerExampleApp());
}

class SmartImagePickerExampleApp extends StatelessWidget {
  const SmartImagePickerExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Image Picker Demo',
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const PickerDemoScreen(),
    );
  }
}

class PickerDemoScreen extends StatefulWidget {
  const PickerDemoScreen({super.key});

  @override
  State<PickerDemoScreen> createState() => _PickerDemoScreenState();
}

class _PickerDemoScreenState extends State<PickerDemoScreen> {
  final _picker = SmartImagePicker();

  SmartPickedImage? _avatar;
  SmartPickedImage? _cover;
  final List<SmartPickedImage> _gallery = [];
  String? _base64Preview;

  static const int _maxGalleryImages = 8;

  Future<void> _pickAvatar() async {
    final result = await _picker.pickImage(
      context,
      config: SmartImagePickerConfig.avatar(
        onError: (err) => _showMessage(err.message),
      ),
    );
    if (result != null && mounted) {
      setState(() => _avatar = result);
    }
  }

  Future<void> _pickCover() async {
    final result = await _picker.pickImage(
      context,
      config: SmartImagePickerConfig.cover(
        onError: (err) => _showMessage(err.message),
      ),
    );
    if (result != null && mounted) {
      setState(() => _cover = result);
    }
  }

  Future<void> _pickMulti() async {
    final remaining = _maxGalleryImages - _gallery.length;
    if (remaining <= 0) {
      _showMessage('Maximum $_maxGalleryImages images allowed.');
      return;
    }

    final results = await _picker.pickMultipleImages(
      context: context,
      limit: remaining,
      config: const SmartImagePickerConfig(
        compressQuality: 80,
        maxWidth: 1080,
        maxHeight: 1080,
        includeBytes: true,
      ),
    );

    if (results.isNotEmpty && mounted) {
      setState(() => _gallery.addAll(results));
    }
  }

  Future<void> _pickBase64() async {
    final dataUri = await _picker.pickImageAsBase64(
      context,
      source: SmartImageSource.gallery,
      config: SmartImagePickerConfig.thumbnail(),
    );
    if (dataUri != null && mounted) {
      setState(() {
        _base64Preview = dataUri.length > 90
            ? '${dataUri.substring(0, 90)}... (${dataUri.length} chars)'
            : dataUri;
      });
    }
  }

  Future<void> _cleanupTemp() async {
    final removed = await _picker.clearTempFiles();
    _showMessage('Cleaned up $removed temporary file(s).');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Image Picker Demo'),
        actions: [
          IconButton(
            onPressed: _cleanupTemp,
            tooltip: 'Clear temp files',
            icon: const Icon(Icons.cleaning_services_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              _avatar != null
                  ? SmartPickedImagePreview(
                      image: _avatar!,
                      width: 84,
                      height: 84,
                      isCircular: true,
                      onRemove: () => setState(() => _avatar = null),
                    )
                  : const CircleAvatar(
                      radius: 42,
                      child: Icon(Icons.person, size: 36),
                    ),
              const SizedBox(width: 16),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _pickAvatar,
                  icon: const Icon(Icons.face_retouching_natural),
                  label: const Text('Pick Avatar (1:1 Circle)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_cover != null) ...[
            SmartPickedImagePreview(
              image: _cover!,
              height: 180,
              showSizeBadge: true,
              onRemove: () => setState(() => _cover = null),
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            onPressed: _pickCover,
            icon: const Icon(Icons.panorama_outlined),
            label: const Text('Pick Cover / News Banner (16:9)'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickMulti,
                  icon: const Icon(Icons.collections_outlined),
                  label: Text(
                    'Multi-Image (${_gallery.length}/$_maxGalleryImages)',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickBase64,
                  icon: const Icon(Icons.code),
                  label: const Text('Pick as Base64'),
                ),
              ),
            ],
          ),
          if (_gallery.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < _gallery.length; i++)
                  SmartPickedImagePreview(
                    image: _gallery[i],
                    width: 100,
                    height: 100,
                    showSizeBadge: true,
                    onRemove: () => setState(() => _gallery.removeAt(i)),
                  ),
              ],
            ),
          ],
          if (_base64Preview != null) ...[
            const SizedBox(height: 16),
            Text(
              'Base64 Data URI:\n$_base64Preview',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
