## 0.1.0

* Extracted and modularized `SmartImagePicker` from *The Eminent News* (`ten`).
* Added `SmartImagePickerConfig` with `avatar`, `cover`, `newsBanner`, and `thumbnail` presets.
* Added `SmartImageSourceSheet` with customizable styling and `customBuilder`.
* Added `SmartPickedImage`, `SmartPickedImagePreview`, Base64/data-URI helpers, `maxFileSizeBytes` validation, permission hooks, temp file cleanup (`clearTempFiles`), and injectable adapters (`ImageSourceAdapter`, `ImageCropAdapter`, `ImageCompressAdapter`).
* Added `CustomImagePicker` drop-in compatibility facade for `ten` migration.
