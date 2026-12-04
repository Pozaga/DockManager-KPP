import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/mock_data.dart';
import '../models/document_model.dart';
import '../services/preferences_service.dart';

abstract interface class DocumentRepository {
  Future<List<DocumentModel>> getDocuments();
  Future<DocumentModel?> getDocumentById(String documentId);
  Future<DocumentModel> addDocument(DocumentModel document);
  Future<DocumentModel> updateDocument(DocumentModel document);
  Future<void> deleteDocument(String documentId);
}

/// Реалізація репозиторію документів на базі Cloud Firestore
/// із колекцією `documents` та підколекцією `documents/{documentId}/attachments`.
class FirestoreDocumentRepository implements DocumentRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final PreferencesService? _preferencesService;

  FirestoreDocumentRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    PreferencesService? preferencesService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance,
        _preferencesService = preferencesService;

  CollectionReference<Map<String, dynamic>> get _documentsRef =>
      _firestore.collection('documents');

  String get _currentUid => _auth.currentUser?.uid ?? '';

  /// Потік документів у реальному часі для поточного користувача.
  Stream<List<DocumentModel>> watchDocuments() {
    final uid = _currentUid;
    if (uid.isEmpty) {
      return Stream.value(const []);
    }

    return _documentsRef
        .where('ownerId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final docs = snapshot.docs
          .map((doc) => DocumentModel.fromFirestore(doc))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return docs;
    });
  }

  @override
  Future<List<DocumentModel>> getDocuments() async {
    final uid = _currentUid;
    if (uid.isEmpty) {
      return const [];
    }

    try {
      final snapshot =
          await _documentsRef.where('ownerId', isEqualTo: uid).get();

      final docs = snapshot.docs
          .map((doc) => DocumentModel.fromFirestore(doc))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      await _preferencesService?.saveDocuments(docs);
      return docs;
    } catch (e) {
      final cached = _preferencesService?.getSavedDocuments();
      if (cached != null) {
        return cached.where((d) => d.ownerId == uid).toList();
      }
      rethrow;
    }
  }

  @override
  Future<DocumentModel?> getDocumentById(String documentId) async {
    final docSnapshot = await _documentsRef.doc(documentId).get();
    if (!docSnapshot.exists) return null;

    final attSnapshot = await _documentsRef
        .doc(documentId)
        .collection('attachments')
        .get();

    final subAttachments = attSnapshot.docs.isNotEmpty
        ? attSnapshot.docs
            .map((d) => AttachmentModel.fromFirestore(d))
            .toList()
        : null;

    return DocumentModel.fromFirestore(
      docSnapshot,
      subcollectionAttachments: subAttachments,
    );
  }

  @override
  Future<DocumentModel> addDocument(DocumentModel document) async {
    final uid = _currentUid;
    if (uid.isEmpty) {
      throw Exception('Користувач не авторизований');
    }

    final docRef = document.documentId.isNotEmpty &&
            !document.documentId.startsWith('doc_')
        ? _documentsRef.doc(document.documentId)
        : _documentsRef.doc();

    final normalizedAttachments = document.attachments
        .map((att) => att.copyWith(documentId: docRef.id))
        .toList();

    final savedDoc = DocumentModel(
      documentId: docRef.id,
      ownerId: uid,
      categoryId: document.categoryId,
      categoryName: document.categoryName,
      title: document.title,
      number: document.number,
      issuer: document.issuer,
      issueDate: document.issueDate,
      expiryDate: document.expiryDate,
      reminderDays: document.reminderDays,
      notes: document.notes,
      attachments: normalizedAttachments,
      createdAt: document.createdAt,
      updatedAt: DateTime.now(),
    );

    final batch = _firestore.batch();
    batch.set(docRef, savedDoc.toFirestore());

    final attCollection = docRef.collection('attachments');
    for (final att in normalizedAttachments) {
      batch.set(attCollection.doc(att.attachmentId), att.toFirestore());
    }

    await batch.commit();
    return savedDoc;
  }

  @override
  Future<DocumentModel> updateDocument(DocumentModel document) async {
    final uid = _currentUid;
    if (uid.isEmpty) {
      throw Exception('Користувач не авторизований');
    }

    final docRef = _documentsRef.doc(document.documentId);
    final normalizedAttachments = document.attachments
        .map((att) => att.copyWith(documentId: document.documentId))
        .toList();

    final updatedDoc = document.copyWith(
      ownerId: uid,
      attachments: normalizedAttachments,
      updatedAt: DateTime.now(),
    );

    final attCollection = docRef.collection('attachments');
    final existingAttSnapshot = await attCollection.get();

    final batch = _firestore.batch();
    batch.set(docRef, updatedDoc.toFirestore(), SetOptions(merge: true));

    final keepIds =
        normalizedAttachments.map((a) => a.attachmentId).toSet();

    for (final existing in existingAttSnapshot.docs) {
      if (!keepIds.contains(existing.id)) {
        batch.delete(existing.reference);
      }
    }

    for (final att in normalizedAttachments) {
      batch.set(attCollection.doc(att.attachmentId), att.toFirestore());
    }

    await batch.commit();
    return updatedDoc;
  }

  @override
  Future<void> deleteDocument(String documentId) async {
    final docRef = _documentsRef.doc(documentId);
    final attSnapshot = await docRef.collection('attachments').get();

    final batch = _firestore.batch();
    for (final attDoc in attSnapshot.docs) {
      batch.delete(attDoc.reference);
    }
    batch.delete(docRef);

    await batch.commit();
  }
}

/// Локальний мок-репозиторій для модульних тестів та автономного режиму.
class MockDocumentRepository implements DocumentRepository {
  final PreferencesService? _preferencesService;
  late final List<DocumentModel> _documents;

  MockDocumentRepository({PreferencesService? preferencesService})
      : _preferencesService = preferencesService {
    if (_preferencesService != null) {
      final saved = _preferencesService!.getSavedDocuments();
      if (saved != null && saved.isNotEmpty) {
        _documents = List.from(saved);
      } else {
        _documents = List.from(MockData.documents);
        _preferencesService!.saveDocuments(_documents);
      }
    } else {
      _documents = List.from(MockData.documents);
    }
  }

  @override
  Future<List<DocumentModel>> getDocuments() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return List.unmodifiable(_documents);
  }

  @override
  Future<DocumentModel?> getDocumentById(String documentId) async {
    try {
      return _documents.firstWhere((d) => d.documentId == documentId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<DocumentModel> addDocument(DocumentModel document) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _documents.insert(0, document);
    await _preferencesService?.saveDocuments(_documents);
    return document;
  }

  @override
  Future<DocumentModel> updateDocument(DocumentModel document) async {
    await Future.delayed(const Duration(milliseconds: 100));
    final index =
        _documents.indexWhere((d) => d.documentId == document.documentId);
    if (index != -1) {
      _documents[index] = document;
      await _preferencesService?.saveDocuments(_documents);
      return document;
    }
    throw Exception('Документ з ID ${document.documentId} не знайдено');
  }

  @override
  Future<void> deleteDocument(String documentId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _documents.removeWhere((d) => d.documentId == documentId);
    await _preferencesService?.saveDocuments(_documents);
  }
}
