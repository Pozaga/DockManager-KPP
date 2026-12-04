import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repositories/document_repository.dart';
import 'document_form_event.dart';
import 'document_form_state.dart';

/// BLoC для керування процесом створення та редагування записів документів
/// у Cloud Firestore (Завдання 7 ЛР №6).
class DocumentFormBloc extends Bloc<DocumentFormEvent, DocumentFormState> {
  final DocumentRepository _documentRepository;

  DocumentFormBloc({required DocumentRepository documentRepository})
      : _documentRepository = documentRepository,
        super(const DocumentFormInitial()) {
    on<CreateDocumentEvent>(_onCreateDocument);
    on<UpdateFormDocumentEvent>(_onUpdateDocument);
    on<ResetDocumentFormEvent>(_onReset);
  }

  Future<void> _onCreateDocument(
    CreateDocumentEvent event,
    Emitter<DocumentFormState> emit,
  ) async {
    emit(const DocumentCreatingState());
    try {
      final saved = await _documentRepository.addDocument(event.document);
      emit(DocumentCreateSuccessState(saved));
    } catch (e) {
      emit(DocumentCreateErrorState('Помилка створення документа: $e'));
    }
  }

  Future<void> _onUpdateDocument(
    UpdateFormDocumentEvent event,
    Emitter<DocumentFormState> emit,
  ) async {
    emit(const DocumentUpdatingState());
    try {
      final updated = await _documentRepository.updateDocument(event.document);
      emit(DocumentUpdateSuccessState(updated));
    } catch (e) {
      emit(DocumentUpdateErrorState('Помилка оновлення документа: $e'));
    }
  }

  void _onReset(
    ResetDocumentFormEvent event,
    Emitter<DocumentFormState> emit,
  ) {
    emit(const DocumentFormInitial());
  }
}
