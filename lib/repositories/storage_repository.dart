import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../core/config/storage_config.dart';

/// Результат завантаження файлу в хмарне сховище.
class UploadedFileResult {
  final String storagePath;
  final String downloadUrl;

  const UploadedFileResult({
    required this.storagePath,
    required this.downloadUrl,
  });
}

/// Абстрактний репозиторій для роботи з хмарним файловим сховищем (Завдання 8 ЛР №6).
abstract interface class StorageRepository {
  Future<UploadedFileResult> uploadDocumentFile({
    required String userId,
    required String documentId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    void Function(double progress)? onProgress,
  });

  Future<UploadedFileResult> uploadAvatarFile({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    void Function(double progress)? onProgress,
  });

  Future<void> deleteFile(String storagePath);

  Future<Uint8List> downloadFileBytes(String downloadUrl);
}

/// Реалізація сховища на базі Firebase Cloud Storage.
class FirebaseStorageRepository implements StorageRepository {
  final FirebaseStorage _storage;
  final Dio _dio;

  FirebaseStorageRepository({
    FirebaseStorage? storage,
    Dio? dio,
  })  : _storage = storage ?? FirebaseStorage.instance,
        _dio = dio ?? Dio();

  String _sanitizeFileName(String fileName) {
    return fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }

  Future<UploadedFileResult> _uploadBytes({
    required String path,
    required Uint8List bytes,
    required String contentType,
    void Function(double progress)? onProgress,
  }) async {
    final ref = _storage.ref().child(path);
    final uploadTask = ref.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );

    final sub = uploadTask.snapshotEvents.listen((snapshot) {
      if (snapshot.totalBytes > 0) {
        onProgress?.call(snapshot.bytesTransferred / snapshot.totalBytes);
      }
    });

    try {
      await uploadTask;
      final downloadUrl = await ref.getDownloadURL();
      onProgress?.call(1.0);
      return UploadedFileResult(
        storagePath: path,
        downloadUrl: downloadUrl,
      );
    } finally {
      await sub.cancel();
    }
  }

  @override
  Future<UploadedFileResult> uploadDocumentFile({
    required String userId,
    required String documentId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    void Function(double progress)? onProgress,
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final safeName = _sanitizeFileName(fileName);
    final path = 'documents/$userId/$documentId/${timestamp}_$safeName';
    return _uploadBytes(
      path: path,
      bytes: bytes,
      contentType: contentType,
      onProgress: onProgress,
    );
  }

  @override
  Future<UploadedFileResult> uploadAvatarFile({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    void Function(double progress)? onProgress,
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final safeName = _sanitizeFileName(fileName);
    final path = 'users/$userId/avatar_${timestamp}_$safeName';
    return _uploadBytes(
      path: path,
      bytes: bytes,
      contentType: contentType,
      onProgress: onProgress,
    );
  }

  @override
  Future<void> deleteFile(String storagePath) async {
    if (storagePath.isEmpty || storagePath.startsWith('temp/')) return;
    try {
      await _storage.ref().child(storagePath).delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') {
        rethrow;
      }
    }
  }

  @override
  Future<Uint8List> downloadFileBytes(String downloadUrl) async {
    final response = await _dio.get<List<int>>(
      downloadUrl,
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const []);
  }
}

/// Реалізація сховища на базі Supabase Storage REST API через Dio (варіант 8b).
class SupabaseStorageRepository implements StorageRepository {
  final Dio _dio;
  final String _supabaseUrl;
  final String _anonKey;
  final String _bucket;

  SupabaseStorageRepository({
    Dio? dio,
    String? supabaseUrl,
    String? anonKey,
    String? bucket,
  })  : _supabaseUrl =
            (supabaseUrl ?? StorageConfig.supabaseUrl).replaceAll(RegExp(r'/+$'), ''),
        _anonKey = anonKey ?? StorageConfig.supabaseAnonKey,
        _bucket = bucket ?? StorageConfig.supabaseBucket,
        _dio = dio ?? Dio();

  String _sanitizeFileName(String fileName) {
    return fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  }

  Future<UploadedFileResult> _uploadBytes({
    required String path,
    required Uint8List bytes,
    required String contentType,
    void Function(double progress)? onProgress,
  }) async {
    final uploadEndpoint = '$_supabaseUrl/storage/v1/object/$_bucket/$path';

    await _dio.post<dynamic>(
      uploadEndpoint,
      data: bytes,
      options: Options(
        headers: {
          'Authorization': 'Bearer $_anonKey',
          'apikey': _anonKey,
          'Content-Type': contentType,
          'x-upsert': 'true',
        },
      ),
      onSendProgress: (sent, total) {
        final effectiveTotal = total > 0 ? total : bytes.length;
        if (effectiveTotal > 0) {
          onProgress?.call(sent / effectiveTotal);
        }
      },
    );

    final publicUrl = '$_supabaseUrl/storage/v1/object/public/$_bucket/$path';
    onProgress?.call(1.0);
    return UploadedFileResult(
      storagePath: path,
      downloadUrl: publicUrl,
    );
  }

  @override
  Future<UploadedFileResult> uploadDocumentFile({
    required String userId,
    required String documentId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    void Function(double progress)? onProgress,
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final safeName = _sanitizeFileName(fileName);
    final path = 'documents/$userId/$documentId/${timestamp}_$safeName';
    return _uploadBytes(
      path: path,
      bytes: bytes,
      contentType: contentType,
      onProgress: onProgress,
    );
  }

  @override
  Future<UploadedFileResult> uploadAvatarFile({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    void Function(double progress)? onProgress,
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final safeName = _sanitizeFileName(fileName);
    final path = 'users/$userId/avatar_${timestamp}_$safeName';
    return _uploadBytes(
      path: path,
      bytes: bytes,
      contentType: contentType,
      onProgress: onProgress,
    );
  }

  @override
  Future<void> deleteFile(String storagePath) async {
    if (storagePath.isEmpty || storagePath.startsWith('temp/')) return;
    await _dio.delete<dynamic>(
      '$_supabaseUrl/storage/v1/object/$_bucket/$storagePath',
      options: Options(
        headers: {
          'Authorization': 'Bearer $_anonKey',
          'apikey': _anonKey,
        },
      ),
    );
  }

  @override
  Future<Uint8List> downloadFileBytes(String downloadUrl) async {
    final response = await _dio.get<List<int>>(
      downloadUrl,
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const []);
  }
}

/// Фабрика створення активного сховища залежно від StorageConfig.
StorageRepository createStorageRepository() {
  if (StorageConfig.activeProvider == CloudStorageProvider.supabase) {
    return SupabaseStorageRepository();
  }
  return FirebaseStorageRepository();
}
