import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/document_model.dart';
import '../../repositories/document_repository.dart';
import '../../repositories/storage_repository.dart';
import 'document_event.dart';
import 'document_state.dart';

class DocumentBloc extends Bloc<DocumentEvent, DocumentState> {
  final DocumentRepository _documentRepository;
  final StorageRepository? _storageRepository;

  DocumentBloc({
    required DocumentRepository documentRepository,
    StorageRepository? storageRepository,
  })  : _documentRepository = documentRepository,
        _storageRepository = storageRepository,
        super(const DocumentInitial()) {
    on<LoadDocuments>(_onLoadDocuments);
    on<AddDocumentEvent>(_onAddDocument);
    on<UpdateDocumentEvent>(_onUpdateDocument);
    on<DeleteDocumentEvent>(_onDeleteDocument);
    on<SearchDocumentsEvent>(_onSearchDocuments);
    on<FilterByCategoryEvent>(_onFilterByCategory);
    on<FilterByStatusEvent>(_onFilterByStatus);
  }

  List<DocumentModel> _filterAndSort({
    required List<DocumentModel> documents,
    required String query,
    required String category,
    required DocumentStatus? status,
  }) {
    final filtered = documents.where((doc) {
      if (query.isNotEmpty) {
        final q = query.toLowerCase();
        final matchTitle = doc.title.toLowerCase().contains(q);
        final matchNumber = doc.number?.toLowerCase().contains(q) ?? false;
        final matchIssuer = doc.issuer?.toLowerCase().contains(q) ?? false;
        if (!matchTitle && !matchNumber && !matchIssuer) return false;
      }

      if (category != 'all' && doc.categoryName != category) {
        return false;
      }

      if (status != null && doc.status != status) {
        return false;
      }

      return true;
    }).toList();

    // Сортування: прострочені й ті, що спливають, ідуть першими
    filtered.sort((a, b) {
      if (a.expiryDate == null && b.expiryDate == null) return 0;
      if (a.expiryDate == null) return 1;
      if (b.expiryDate == null) return -1;
      return a.expiryDate!.compareTo(b.expiryDate!);
    });

    return filtered;
  }

  DocumentLoaded _buildLoadedState(List<DocumentModel> documents) {
    String query = '';
    String category = 'all';
    DocumentStatus? status;

    if (state is DocumentLoaded) {
      final current = state as DocumentLoaded;
      query = current.searchQuery;
      category = current.selectedCategory;
      status = current.selectedStatus;
    }

    final filtered = _filterAndSort(
      documents: documents,
      query: query,
      category: category,
      status: status,
    );

    return DocumentLoaded(
      allDocuments: documents,
      filteredDocuments: filtered,
      searchQuery: query,
      selectedCategory: category,
      selectedStatus: status,
    );
  }

  Future<void> _onLoadDocuments(
    LoadDocuments event,
    Emitter<DocumentState> emit,
  ) async {
    emit(const DocumentLoading());
    try {
      final documents = await _documentRepository.getDocuments();
      final filtered = _filterAndSort(
        documents: documents,
        query: '',
        category: 'all',
        status: null,
      );

      emit(DocumentLoaded(
        allDocuments: documents,
        filteredDocuments: filtered,
        searchQuery: '',
        selectedCategory: 'all',
        selectedStatus: null,
      ));
    } catch (e) {
      emit(DocumentError('Помилка завантаження документів: $e'));
    }
  }

  Future<void> _onAddDocument(
    AddDocumentEvent event,
    Emitter<DocumentState> emit,
  ) async {
    try {
      await _documentRepository.addDocument(event.document);
      final documents = await _documentRepository.getDocuments();
      emit(_buildLoadedState(documents));
    } catch (e) {
      emit(DocumentError('Помилка додавання документа: $e'));
    }
  }

  Future<void> _onUpdateDocument(
    UpdateDocumentEvent event,
    Emitter<DocumentState> emit,
  ) async {
    try {
      await _documentRepository.updateDocument(event.document);
      final documents = await _documentRepository.getDocuments();
      emit(_buildLoadedState(documents));
    } catch (e) {
      emit(DocumentError('Помилка оновлення документа: $e'));
    }
  }

  Future<void> _onDeleteDocument(
    DeleteDocumentEvent event,
    Emitter<DocumentState> emit,
  ) async {
    try {
      // Видалення прикріплених файлів із хмарного сховища (FR7)
      if (_storageRepository != null) {
        final existing =
            await _documentRepository.getDocumentById(event.documentId);
        if (existing != null) {
          for (final att in existing.attachments) {
            try {
              await _storageRepository!.deleteFile(att.storagePath);
            } catch (_) {}
          }
        }
      }

      await _documentRepository.deleteDocument(event.documentId);
      final documents = await _documentRepository.getDocuments();
      emit(_buildLoadedState(documents));
    } catch (e) {
      emit(DocumentError('Помилка видалення документа: $e'));
    }
  }

  void _onSearchDocuments(
    SearchDocumentsEvent event,
    Emitter<DocumentState> emit,
  ) {
    if (state is DocumentLoaded) {
      final current = state as DocumentLoaded;
      final filtered = _filterAndSort(
        documents: current.allDocuments,
        query: event.query,
        category: current.selectedCategory,
        status: current.selectedStatus,
      );

      emit(current.copyWith(
        searchQuery: event.query,
        filteredDocuments: filtered,
      ));
    }
  }

  void _onFilterByCategory(
    FilterByCategoryEvent event,
    Emitter<DocumentState> emit,
  ) {
    if (state is DocumentLoaded) {
      final current = state as DocumentLoaded;
      final filtered = _filterAndSort(
        documents: current.allDocuments,
        query: current.searchQuery,
        category: event.categoryName,
        status: current.selectedStatus,
      );

      emit(current.copyWith(
        selectedCategory: event.categoryName,
        filteredDocuments: filtered,
      ));
    }
  }

  void _onFilterByStatus(
    FilterByStatusEvent event,
    Emitter<DocumentState> emit,
  ) {
    if (state is DocumentLoaded) {
      final current = state as DocumentLoaded;
      final newStatus =
          current.selectedStatus == event.status ? null : event.status;
      final filtered = _filterAndSort(
        documents: current.allDocuments,
        query: current.searchQuery,
        category: current.selectedCategory,
        status: newStatus,
      );

      emit(DocumentLoaded(
        allDocuments: current.allDocuments,
        filteredDocuments: filtered,
        searchQuery: current.searchQuery,
        selectedCategory: current.selectedCategory,
        selectedStatus: newStatus,
      ));
    }
  }
}
