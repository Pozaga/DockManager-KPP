import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/category/category_bloc.dart';
import '../../blocs/category/category_state.dart';
import '../../blocs/document/document_bloc.dart';
import '../../blocs/document/document_event.dart';
import '../../blocs/document_form/document_form_bloc.dart';
import '../../blocs/document_form/document_form_event.dart';
import '../../blocs/document_form/document_form_state.dart';
import '../../blocs/storage/storage_bloc.dart';
import '../../blocs/storage/storage_event.dart';
import '../../blocs/storage/storage_state.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../data/mock_data.dart';
import '../../models/category_model.dart';
import '../../models/document_model.dart';

/// Екран створення та редагування документа (FR5, FR9, Завдання 7-8 ЛР №6).
class DocumentFormScreen extends StatefulWidget {
  final DocumentModel? document;

  const DocumentFormScreen({super.key, this.document});

  @override
  State<DocumentFormScreen> createState() => _DocumentFormScreenState();
}

class _DocumentFormScreenState extends State<DocumentFormScreen> {
  static const int _maxFileBytes = 10 * 1024 * 1024; // 10 МБ (FR9 / NFR4)

  late final TextEditingController _titleController;
  late final TextEditingController _numberController;
  late final TextEditingController _issuerController;
  late final TextEditingController _issueDateController;
  late final TextEditingController _expiryDateController;
  late final TextEditingController _notesController;

  late final String _draftDocumentId;
  late String _selectedCategoryId;
  DateTime? _issueDate;
  DateTime? _expiryDate;
  late bool _isPermanent;
  late int _reminderDays;
  late List<AttachmentModel> _attachments;

  @override
  void initState() {
    super.initState();
    final doc = widget.document;
    _draftDocumentId = doc?.documentId ?? _generateDocumentId();

    _issueDate = doc?.issueDate ?? DateTime.now();
    _isPermanent = doc?.isPermanent ?? false;
    _expiryDate = _isPermanent
        ? null
        : (doc?.expiryDate ?? DateTime.now().add(const Duration(days: 365)));

    _titleController = TextEditingController(text: doc?.title ?? '');
    _numberController = TextEditingController(text: doc?.number ?? '');
    _issuerController = TextEditingController(text: doc?.issuer ?? '');
    _issueDateController =
        TextEditingController(text: _formatDate(_issueDate));
    _expiryDateController = TextEditingController(
      text: _isPermanent ? '' : _formatDate(_expiryDate),
    );
    _notesController = TextEditingController(text: doc?.notes ?? '');

    final categoryState = context.read<CategoryBloc>().state;
    final availableCategories = categoryState is CategoryLoaded &&
            categoryState.categories.isNotEmpty
        ? categoryState.categories
        : MockData.categories;

    _selectedCategoryId = doc?.categoryId ?? availableCategories.first.categoryId;
    if (!availableCategories.any((c) => c.categoryId == _selectedCategoryId)) {
      _selectedCategoryId = availableCategories.first.categoryId;
    }

    _reminderDays = doc?.reminderDays ?? 30;
    _attachments = List.from(doc?.attachments ?? const []);

    context.read<DocumentFormBloc>().add(const ResetDocumentFormEvent());
  }

  String _generateDocumentId() {
    try {
      return FirebaseFirestore.instance.collection('documents').doc().id;
    } catch (_) {
      return 'doc_${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d.$m.${date.year}';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _numberController.dispose();
    _issuerController.dispose();
    _issueDateController.dispose();
    _expiryDateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickIssueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _issueDate ?? DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _issueDate = picked;
        _issueDateController.text = _formatDate(picked);
      });
    }
  }

  Future<void> _pickExpiryDate() async {
    if (_isPermanent) return;
    final picked = await showDatePicker(
      context: context,
      initialDate:
          _expiryDate ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime(1950),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _expiryDate = picked;
        _expiryDateController.text = _formatDate(picked);
      });
    }
  }

  Future<void> _pickAndUploadFile() async {
    final pickedFile = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (pickedFile == null) return;

    final bytes = await pickedFile.readAsBytes();

    if (!mounted) return;

    if (bytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не вдалося зчитати вибраний файл.'),
          backgroundColor: AppColors.statusExpired,
        ),
      );
      return;
    }

    if (bytes.length > _maxFileBytes) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Розмір файлу перевищує обмеження 10 МБ (FR9).'),
          backgroundColor: AppColors.statusExpired,
        ),
      );
      return;
    }

    final ext = (pickedFile.extension ?? '').toLowerCase();
    String fileType;
    String contentType;
    switch (ext) {
      case 'pdf':
        fileType = 'PDF';
        contentType = 'application/pdf';
        break;
      case 'png':
        fileType = 'PNG';
        contentType = 'image/png';
        break;
      case 'jpg':
      case 'jpeg':
        fileType = 'JPG';
        contentType = 'image/jpeg';
        break;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Підтримуються лише файли PDF, JPG або PNG.'),
            backgroundColor: AppColors.statusExpired,
          ),
        );
        return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'usr_001';

    context.read<StorageBloc>().add(
          UploadDocumentFileEvent(
            userId: uid,
            documentId: _draftDocumentId,
            fileName: pickedFile.name,
            fileType: fileType,
            bytes: bytes,
            contentType: contentType,
          ),
        );
  }

  void _handleSave(List<CategoryModel> categories) {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Вкажіть назву документа!')),
      );
      return;
    }

    if (!_isPermanent &&
        _issueDate != null &&
        _expiryDate != null &&
        _expiryDate!.isBefore(_issueDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Дата закінчення не може бути раніше дати видачі!'),
          backgroundColor: AppColors.statusExpired,
        ),
      );
      return;
    }

    final cat = categories.firstWhere(
      (c) => c.categoryId == _selectedCategoryId,
      orElse: () => categories.first,
    );

    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'usr_001';
    final now = DateTime.now();

    final docToSave = DocumentModel(
      documentId: _draftDocumentId,
      ownerId: widget.document?.ownerId ?? uid,
      categoryId: cat.categoryId,
      categoryName: cat.name,
      title: _titleController.text.trim(),
      number: _numberController.text.trim(),
      issuer: _issuerController.text.trim(),
      issueDate: _issueDate,
      expiryDate: _isPermanent ? null : _expiryDate,
      reminderDays: _reminderDays,
      notes: _notesController.text.trim(),
      attachments: _attachments,
      createdAt: widget.document?.createdAt ?? now,
      updatedAt: now,
    );

    if (widget.document == null) {
      context.read<DocumentFormBloc>().add(CreateDocumentEvent(docToSave));
    } else {
      context.read<DocumentFormBloc>().add(UpdateFormDocumentEvent(docToSave));
    }
  }

  Widget _buildSectionHeader(String number, String title, bool isDark) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color:
                isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isEdit = widget.document != null;

    final categoryState = context.watch<CategoryBloc>().state;
    final categories = categoryState is CategoryLoaded &&
            categoryState.categories.isNotEmpty
        ? categoryState.categories
        : MockData.categories;

    final effectiveSelectedCategoryId =
        categories.any((c) => c.categoryId == _selectedCategoryId)
            ? _selectedCategoryId
            : categories.first.categoryId;

    return MultiBlocListener(
      listeners: [
        BlocListener<DocumentFormBloc, DocumentFormState>(
          listener: (context, state) {
            if (state is DocumentCreateSuccessState) {
              context.read<DocumentBloc>().add(const LoadDocuments());
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Документ збережено'),
                  backgroundColor: AppColors.statusActive,
                ),
              );
              Navigator.of(context).pop(state.document);
            } else if (state is DocumentUpdateSuccessState) {
              context.read<DocumentBloc>().add(const LoadDocuments());
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Документ оновлено'),
                  backgroundColor: AppColors.statusActive,
                ),
              );
              Navigator.of(context).pop(state.document);
            } else if (state is DocumentCreateErrorState) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: AppColors.statusExpired,
                ),
              );
            } else if (state is DocumentUpdateErrorState) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: AppColors.statusExpired,
                ),
              );
            }
          },
        ),
        BlocListener<StorageBloc, StorageState>(
          listener: (context, state) {
            if (state is StorageDocumentUploadSuccess) {
              setState(() {
                _attachments.add(state.attachment);
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      'Файл «${state.attachment.fileName}» завантажено у хмарне сховище'),
                  backgroundColor: AppColors.statusActive,
                ),
              );
            } else if (state is StorageError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: AppColors.statusExpired,
                ),
              );
            }
          },
        ),
      ],
      child: BlocBuilder<DocumentFormBloc, DocumentFormState>(
        builder: (context, formState) {
          final isSaving = formState is DocumentCreatingState ||
              formState is DocumentUpdatingState;

          return Scaffold(
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: isSaving ? null : () => Navigator.of(context).pop(),
              ),
              title: Text(
                isEdit ? 'Редагувати документ' : 'Додати документ',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
              ),
              actions: [
                CustomButton(
                  text: 'Скасувати',
                  variant: ButtonVariant.secondary,
                  height: 38,
                  onPressed:
                      isSaving ? null : () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 10),
                CustomButton(
                  text: 'Зберегти',
                  variant: ButtonVariant.primary,
                  height: 38,
                  isLoading: isSaving,
                  onPressed: () => _handleSave(categories),
                ),
                const SizedBox(width: 20),
              ],
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 820),
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color:
                        isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color:
                          isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Основне
                      _buildSectionHeader('1', 'Основне', isDark),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 6,
                            child: CustomTextField(
                              label: 'Назва *',
                              controller: _titleController,
                              hintText: 'наприклад, Паспорт громадянина України',
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Категорія *',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? AppColors.textSecondaryDark
                                        : AppColors.textSecondaryLight,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  key: ValueKey(
                                      'form_cat_$effectiveSelectedCategoryId'),
                                  initialValue: effectiveSelectedCategoryId,
                                  items: categories.map((c) {
                                    return DropdownMenuItem(
                                      value: c.categoryId,
                                      child: Text(c.name),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() {
                                        _selectedCategoryId = val;
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: CustomTextField(
                              label: 'Серія / номер',
                              controller: _numberController,
                              hintText: 'CH 123456',
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: CustomTextField(
                              label: 'Орган видачі',
                              controller: _issuerController,
                              hintText: 'ДМС України',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // 2. Строки дії
                      _buildSectionHeader('2', 'Строки дії', isDark),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: CustomTextField(
                              label: 'Дата видачі',
                              controller: _issueDateController,
                              hintText: 'ДД.ММ.РРРР',
                              readOnly: true,
                              onTap: _pickIssueDate,
                              suffixIcon: const Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: CustomTextField(
                              label: 'Дійсний до',
                              controller: _expiryDateController,
                              hintText: _isPermanent
                                  ? 'Безстроковий'
                                  : 'ДД.ММ.РРРР',
                              readOnly: true,
                              onTap: _isPermanent ? null : _pickExpiryDate,
                              suffixIcon: const Icon(
                                Icons.calendar_today_outlined,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Checkbox(
                            value: _isPermanent,
                            onChanged: (val) {
                              setState(() {
                                _isPermanent = val ?? false;
                                if (_isPermanent) {
                                  _expiryDateController.text = '';
                                } else {
                                  _expiryDate ??= DateTime.now()
                                      .add(const Duration(days: 365));
                                  _expiryDateController.text =
                                      _formatDate(_expiryDate);
                                }
                              });
                            },
                          ),
                          const Text('Безстроковий',
                              style: TextStyle(fontSize: 14)),
                          const Spacer(),
                          SizedBox(
                            width: 220,
                            child: DropdownButtonFormField<int>(
                              initialValue: _reminderDays,
                              decoration: const InputDecoration(
                                  labelText: 'Нагадати за (днів)'),
                              items: const [
                                DropdownMenuItem(
                                    value: 0, child: Text('Без нагадування')),
                                DropdownMenuItem(
                                    value: 7, child: Text('За 7 днів')),
                                DropdownMenuItem(
                                    value: 14, child: Text('За 14 днів')),
                                DropdownMenuItem(
                                    value: 30, child: Text('За 30 днів')),
                                DropdownMenuItem(
                                    value: 60, child: Text('За 60 днів')),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _reminderDays = val;
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),

                      // 3. Нотатки та файли
                      _buildSectionHeader('3', 'Нотатки та файли', isDark),
                      const SizedBox(height: 16),
                      CustomTextField(
                        label: 'Нотатки',
                        controller: _notesController,
                        hintText:
                            'Додаткові примітки, місце зберігання оригіналу...',
                        maxLines: 3,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Електронні копії (PDF, JPG, PNG до 10 МБ)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                      const SizedBox(height: 10),
                      BlocBuilder<StorageBloc, StorageState>(
                        builder: (context, storageState) {
                          final isUploading = storageState is StorageUploading;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              OutlinedButton.icon(
                                onPressed:
                                    isUploading ? null : _pickAndUploadFile,
                                icon:
                                    const Icon(Icons.upload_file_outlined, size: 18),
                                label: Text(isUploading
                                    ? 'Завантаження ${storageState.fileName}...'
                                    : 'Додати файл у хмарне сховище (PDF, JPG, PNG)'),
                              ),
                              if (isUploading) ...[
                                const SizedBox(height: 10),
                                LinearProgressIndicator(
                                  value: storageState.progress > 0
                                      ? storageState.progress
                                      : null,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${(storageState.progress * 100).toStringAsFixed(0)}%',
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      ..._attachments.map((att) => Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.borderDark
                                    : AppColors.borderLight,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  att.isPdf
                                      ? Icons.picture_as_pdf
                                      : Icons.image_outlined,
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(att.fileName,
                                          style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500)),
                                      Text(
                                        '${att.formattedSize} • ${att.fileType}',
                                        style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textMutedLight),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      size: 18, color: Colors.grey),
                                  onPressed: () {
                                    if (att.storagePath.isNotEmpty &&
                                        !att.storagePath.startsWith('temp/')) {
                                      context.read<StorageBloc>().add(
                                          DeleteStorageFileEvent(
                                              att.storagePath));
                                    }
                                    setState(() {
                                      _attachments.remove(att);
                                    });
                                  },
                                ),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
