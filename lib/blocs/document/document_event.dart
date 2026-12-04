import '../../core/widgets/status_badge.dart';
import '../../models/document_model.dart';

abstract class DocumentEvent {
  const DocumentEvent();
}

class LoadDocuments extends DocumentEvent {
  const LoadDocuments();
}

class AddDocumentEvent extends DocumentEvent {
  final DocumentModel document;

  const AddDocumentEvent(this.document);
}

class UpdateDocumentEvent extends DocumentEvent {
  final DocumentModel document;

  const UpdateDocumentEvent(this.document);
}

class DeleteDocumentEvent extends DocumentEvent {
  final String documentId;
  final String documentTitle;

  const DeleteDocumentEvent({
    required this.documentId,
    required this.documentTitle,
  });
}

class SearchDocumentsEvent extends DocumentEvent {
  final String query;

  const SearchDocumentsEvent(this.query);
}

class FilterByCategoryEvent extends DocumentEvent {
  final String categoryName; // 'all' або конкретна назва

  const FilterByCategoryEvent(this.categoryName);
}

class FilterByStatusEvent extends DocumentEvent {
  final DocumentStatus? status;

  const FilterByStatusEvent(this.status);
}

