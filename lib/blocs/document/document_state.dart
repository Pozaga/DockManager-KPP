import '../../core/widgets/status_badge.dart';
import '../../models/document_model.dart';

abstract class DocumentState {
  const DocumentState();
}

class DocumentInitial extends DocumentState {
  const DocumentInitial();
}

class DocumentLoading extends DocumentState {
  const DocumentLoading();
}

class DocumentLoaded extends DocumentState {
  final List<DocumentModel> allDocuments;
  final List<DocumentModel> filteredDocuments;
  final String searchQuery;
  final String selectedCategory;
  final DocumentStatus? selectedStatus;

  const DocumentLoaded({
    required this.allDocuments,
    required this.filteredDocuments,
    this.searchQuery = '',
    this.selectedCategory = 'all',
    this.selectedStatus,
  });

  int get totalCount => allDocuments.length;
  int get expiringCount =>
      allDocuments.where((d) => d.status == DocumentStatus.expiring).length;
  int get expiredCount =>
      allDocuments.where((d) => d.status == DocumentStatus.expired).length;
  int get activeCount =>
      allDocuments.where((d) => d.status == DocumentStatus.active).length;

  DocumentLoaded copyWith({
    List<DocumentModel>? allDocuments,
    List<DocumentModel>? filteredDocuments,
    String? searchQuery,
    String? selectedCategory,
    DocumentStatus? selectedStatus,
    bool clearStatus = false,
  }) {
    return DocumentLoaded(
      allDocuments: allDocuments ?? this.allDocuments,
      filteredDocuments: filteredDocuments ?? this.filteredDocuments,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedStatus: clearStatus ? null : (selectedStatus ?? this.selectedStatus),
    );
  }
}

class DocumentOperationSuccess extends DocumentState {
  final String message;

  const DocumentOperationSuccess(this.message);
}

class DocumentError extends DocumentState {
  final String message;

  const DocumentError(this.message);
}

