import 'dart:typed_data';
import '../../models/document_model.dart';

abstract class StorageState {
  const StorageState();
}

class StorageInitial extends StorageState {
  const StorageInitial();
}

class StorageUploading extends StorageState {
  final String fileName;
  final double progress;

  const StorageUploading({
    required this.fileName,
    required this.progress,
  });
}

class StorageDocumentUploadSuccess extends StorageState {
  final AttachmentModel attachment;

  const StorageDocumentUploadSuccess(this.attachment);
}

class StorageAvatarUploadSuccess extends StorageState {
  final String downloadUrl;

  const StorageAvatarUploadSuccess(this.downloadUrl);
}

class StorageDownloading extends StorageState {
  final String fileName;

  const StorageDownloading(this.fileName);
}

class StorageDownloadSuccess extends StorageState {
  final String fileName;
  final Uint8List bytes;

  const StorageDownloadSuccess({
    required this.fileName,
    required this.bytes,
  });
}

class StorageError extends StorageState {
  final String message;

  const StorageError(this.message);
}
