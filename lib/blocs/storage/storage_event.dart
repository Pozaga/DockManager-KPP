import 'dart:typed_data';

abstract class StorageEvent {
  const StorageEvent();
}

class UploadDocumentFileEvent extends StorageEvent {
  final String userId;
  final String documentId;
  final String fileName;
  final String fileType;
  final Uint8List bytes;
  final String contentType;

  const UploadDocumentFileEvent({
    required this.userId,
    required this.documentId,
    required this.fileName,
    required this.fileType,
    required this.bytes,
    required this.contentType,
  });
}

class UploadAvatarFileEvent extends StorageEvent {
  final String userId;
  final String fileName;
  final Uint8List bytes;
  final String contentType;

  const UploadAvatarFileEvent({
    required this.userId,
    required this.fileName,
    required this.bytes,
    required this.contentType,
  });
}

class DeleteStorageFileEvent extends StorageEvent {
  final String storagePath;

  const DeleteStorageFileEvent(this.storagePath);
}

class DownloadStorageFileEvent extends StorageEvent {
  final String fileName;
  final String downloadUrl;

  const DownloadStorageFileEvent({
    required this.fileName,
    required this.downloadUrl,
  });
}
