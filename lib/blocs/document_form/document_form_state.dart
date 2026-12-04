import '../../models/document_model.dart';

abstract class DocumentFormState {
  const DocumentFormState();
}

class DocumentFormInitial extends DocumentFormState {
  const DocumentFormInitial();
}

class DocumentCreatingState extends DocumentFormState {
  const DocumentCreatingState();
}

class DocumentCreateSuccessState extends DocumentFormState {
  final DocumentModel document;

  const DocumentCreateSuccessState(this.document);
}

class DocumentCreateErrorState extends DocumentFormState {
  final String message;

  const DocumentCreateErrorState(this.message);
}

class DocumentUpdatingState extends DocumentFormState {
  const DocumentUpdatingState();
}

class DocumentUpdateSuccessState extends DocumentFormState {
  final DocumentModel document;

  const DocumentUpdateSuccessState(this.document);
}

class DocumentUpdateErrorState extends DocumentFormState {
  final String message;

  const DocumentUpdateErrorState(this.message);
}
