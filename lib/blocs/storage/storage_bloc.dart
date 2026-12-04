import 'package:flutter_bloc/flutter_bloc.dart';
import '../../models/document_model.dart';
import '../../repositories/storage_repository.dart';
import 'storage_event.dart';
import 'storage_state.dart';

/// BLoC для керування завантаженням, видаленням та отриманням файлів
/// із хмарного сховища (Завдання 8 ЛР №6).
class StorageBloc extends Bloc<StorageEvent, StorageState> {
  final StorageRepository _storageRepository;

  StorageBloc({required StorageRepository storageRepository})
      : _storageRepository = storageRepository,
        super(const StorageInitial()) {
    on<UploadDocumentFileEvent>(_onUploadDocumentFile);
    on<UploadAvatarFileEvent>(_onUploadAvatarFile);
    on<DeleteStorageFileEvent>(_onDeleteStorageFile);
    on<DownloadStorageFileEvent>(_onDownloadStorageFile);
  }

  Future<void> _onUploadDocumentFile(
    UploadDocumentFileEvent event,
    Emitter<StorageState> emit,
  ) async {
    emit(StorageUploading(fileName: event.fileName, progress: 0.0));
    try {
      final result = await _storageRepository.uploadDocumentFile(
        userId: event.userId,
        documentId: event.documentId,
        fileName: event.fileName,
        bytes: event.bytes,
        contentType: event.contentType,
        onProgress: (progress) {
          if (!emit.isDone) {
            emit(StorageUploading(fileName: event.fileName, progress: progress));
          }
        },
      );

      final attachment = AttachmentModel(
        attachmentId: 'att_${DateTime.now().millisecondsSinceEpoch}',
        documentId: event.documentId,
        fileName: event.fileName,
        fileType: event.fileType,
        sizeBytes: event.bytes.length,
        storagePath: result.storagePath,
        downloadUrl: result.downloadUrl,
        uploadedAt: DateTime.now(),
      );

      emit(StorageDocumentUploadSuccess(attachment));
    } catch (e) {
      emit(StorageError('Помилка завантаження файлу в хмарне сховище: $e'));
    }
  }

  Future<void> _onUploadAvatarFile(
    UploadAvatarFileEvent event,
    Emitter<StorageState> emit,
  ) async {
    emit(StorageUploading(fileName: event.fileName, progress: 0.0));
    try {
      final result = await _storageRepository.uploadAvatarFile(
        userId: event.userId,
        fileName: event.fileName,
        bytes: event.bytes,
        contentType: event.contentType,
        onProgress: (progress) {
          if (!emit.isDone) {
            emit(StorageUploading(fileName: event.fileName, progress: progress));
          }
        },
      );
      emit(StorageAvatarUploadSuccess(result.downloadUrl));
    } catch (e) {
      emit(StorageError('Помилка завантаження фото профілю: $e'));
    }
  }

  Future<void> _onDeleteStorageFile(
    DeleteStorageFileEvent event,
    Emitter<StorageState> emit,
  ) async {
    try {
      await _storageRepository.deleteFile(event.storagePath);
    } catch (e) {
      emit(StorageError('Не вдалося видалити файл зі сховища: $e'));
    }
  }

  Future<void> _onDownloadStorageFile(
    DownloadStorageFileEvent event,
    Emitter<StorageState> emit,
  ) async {
    emit(StorageDownloading(event.fileName));
    try {
      final bytes =
          await _storageRepository.downloadFileBytes(event.downloadUrl);
      emit(StorageDownloadSuccess(fileName: event.fileName, bytes: bytes));
    } catch (e) {
      emit(StorageError('Помилка завантаження файлу: $e'));
    }
  }
}
