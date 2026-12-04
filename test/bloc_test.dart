import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:dockeeper/blocs/document/document_bloc.dart';
import 'package:dockeeper/blocs/document/document_event.dart';
import 'package:dockeeper/blocs/document/document_state.dart';
import 'package:dockeeper/blocs/document_form/document_form_bloc.dart';
import 'package:dockeeper/blocs/document_form/document_form_event.dart';
import 'package:dockeeper/blocs/document_form/document_form_state.dart';
import 'package:dockeeper/blocs/category/category_bloc.dart';
import 'package:dockeeper/blocs/category/category_event.dart';
import 'package:dockeeper/blocs/category/category_state.dart';
import 'package:dockeeper/blocs/storage/storage_bloc.dart';
import 'package:dockeeper/blocs/storage/storage_event.dart';
import 'package:dockeeper/blocs/storage/storage_state.dart';
import 'package:dockeeper/models/category_model.dart';
import 'package:dockeeper/models/document_model.dart';
import 'package:dockeeper/repositories/document_repository.dart';
import 'package:dockeeper/repositories/category_repository.dart';
import 'package:dockeeper/repositories/storage_repository.dart';
import 'package:flutter/material.dart';

class _FakeStorageRepository implements StorageRepository {
  @override
  Future<UploadedFileResult> uploadDocumentFile({
    required String userId,
    required String documentId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(0.5);
    onProgress?.call(1.0);
    return UploadedFileResult(
      storagePath: 'documents/$userId/$documentId/$fileName',
      downloadUrl: 'https://example.com/$fileName',
    );
  }

  @override
  Future<UploadedFileResult> uploadAvatarFile({
    required String userId,
    required String fileName,
    required Uint8List bytes,
    required String contentType,
    void Function(double progress)? onProgress,
  }) async {
    onProgress?.call(1.0);
    return UploadedFileResult(
      storagePath: 'users/$userId/$fileName',
      downloadUrl: 'https://example.com/$fileName',
    );
  }

  @override
  Future<void> deleteFile(String storagePath) async {}

  @override
  Future<Uint8List> downloadFileBytes(String downloadUrl) async {
    return Uint8List.fromList([1, 2, 3]);
  }
}

void main() {
  group('DocumentBloc Tests (ЛР №5)', () {
    late DocumentRepository repo;
    late DocumentBloc bloc;

    setUp(() {
      repo = MockDocumentRepository();
      bloc = DocumentBloc(documentRepository: repo);
    });

    tearDown(() {
      bloc.close();
    });

    test('Initial state is DocumentInitial', () {
      expect(bloc.state, isA<DocumentInitial>());
    });

    test('LoadDocuments emits DocumentLoading then DocumentLoaded', () async {
      bloc.add(const LoadDocuments());
      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<DocumentLoading>(),
          isA<DocumentLoaded>(),
        ]),
      );
      final state = bloc.state as DocumentLoaded;
      expect(state.allDocuments.isNotEmpty, true);
    });

    test('Search and filter documents works correctly', () async {
      bloc.add(const LoadDocuments());
      await bloc.stream.firstWhere((s) => s is DocumentLoaded);

      bloc.add(const SearchDocumentsEvent('Паспорт'));
      await expectLater(
        bloc.stream,
        emits(predicate<DocumentState>((s) {
          if (s is DocumentLoaded) {
            return s.filteredDocuments.any((d) => d.title.contains('Паспорт'));
          }
          return false;
        })),
      );
    });
  });

  group('CategoryBloc Tests (ЛР №5)', () {
    late CategoryRepository repo;
    late CategoryBloc bloc;

    setUp(() {
      repo = MockCategoryRepository();
      bloc = CategoryBloc(categoryRepository: repo);
    });

    tearDown(() {
      bloc.close();
    });

    test('AddCategoryEvent adds category to list', () async {
      bloc.add(const LoadCategories());
      await bloc.stream.firstWhere((s) => s is CategoryLoaded);

      bloc.add(const AddCategoryEvent(
        name: 'Страхування',
        color: Colors.teal,
      ));

      await expectLater(
        bloc.stream,
        emits(predicate<CategoryState>((s) {
          if (s is CategoryLoaded) {
            return s.categories.any((c) => c.name == 'Страхування');
          }
          return false;
        })),
      );
    });

    test('Delete category with documents triggers CategoryError', () async {
      bloc.add(const LoadCategories());
      await bloc.stream.firstWhere((s) => s is CategoryLoaded);

      final nonDeletable = CategoryModel(
        categoryId: 'cat_test',
        ownerId: 'usr_001',
        name: 'Особисті',
        color: Colors.blue,
        documentCount: 2,
        createdAt: DateTime.now(),
      );

      bloc.add(DeleteCategoryEvent(nonDeletable));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<CategoryError>(),
          isA<CategoryLoaded>(),
        ]),
      );
    });
  });

  group('DocumentFormBloc & StorageBloc Tests (ЛР №6)', () {
    late DocumentRepository docRepo;
    late DocumentFormBloc formBloc;
    late StorageBloc storageBloc;

    setUp(() {
      docRepo = MockDocumentRepository();
      formBloc = DocumentFormBloc(documentRepository: docRepo);
      storageBloc = StorageBloc(storageRepository: _FakeStorageRepository());
    });

    tearDown(() {
      formBloc.close();
      storageBloc.close();
    });

    test('CreateDocumentEvent emits DocumentCreatingState then DocumentCreateSuccessState', () async {
      final doc = DocumentModel(
        documentId: 'doc_new',
        ownerId: 'usr_001',
        categoryId: 'cat_personal',
        categoryName: 'Особисті',
        title: 'Закордонний паспорт',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      formBloc.add(CreateDocumentEvent(doc));

      await expectLater(
        formBloc.stream,
        emitsInOrder([
          isA<DocumentCreatingState>(),
          isA<DocumentCreateSuccessState>(),
        ]),
      );
    });

    test('UpdateFormDocumentEvent emits DocumentUpdatingState then DocumentUpdateSuccessState', () async {
      final existing = (await docRepo.getDocuments()).first;
      final updated = existing.copyWith(title: 'Оновлений паспорт');

      formBloc.add(UpdateFormDocumentEvent(updated));

      await expectLater(
        formBloc.stream,
        emitsInOrder([
          isA<DocumentUpdatingState>(),
          isA<DocumentUpdateSuccessState>(),
        ]),
      );
    });

    test('UploadDocumentFileEvent emits StorageUploading then StorageDocumentUploadSuccess', () async {
      storageBloc.add(
        UploadDocumentFileEvent(
          userId: 'usr_001',
          documentId: 'doc_1',
          fileName: 'scan.pdf',
          fileType: 'PDF',
          bytes: Uint8List.fromList([10, 20, 30]),
          contentType: 'application/pdf',
        ),
      );

      await expectLater(
        storageBloc.stream,
        emitsThrough(isA<StorageDocumentUploadSuccess>()),
      );
    });
  });
}
