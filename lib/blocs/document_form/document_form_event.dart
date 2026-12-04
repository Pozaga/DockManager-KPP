import '../../models/document_model.dart';

abstract class DocumentFormEvent {
  const DocumentFormEvent();
}

class CreateDocumentEvent extends DocumentFormEvent {
  final DocumentModel document;

  const CreateDocumentEvent(this.document);
}

class UpdateFormDocumentEvent extends DocumentFormEvent {
  final DocumentModel document;

  const UpdateFormDocumentEvent(this.document);
}

class ResetDocumentFormEvent extends DocumentFormEvent {
  const ResetDocumentFormEvent();
}
