import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../blocs/document/document_bloc.dart';
import '../../blocs/document/document_event.dart';
import '../../blocs/storage/storage_bloc.dart';
import '../../blocs/storage/storage_event.dart';
import '../../blocs/storage/storage_state.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/document_model.dart';
import 'delete_confirmation_dialog.dart';
import 'document_form_screen.dart';

/// Екран перегляду деталей документа та його електронних копій (FR6, FR9).
class DocumentDetailScreen extends StatefulWidget {
  final DocumentModel document;
  final VoidCallback? onDocumentChanged;

  const DocumentDetailScreen({
    super.key,
    required this.document,
    this.onDocumentChanged,
  });

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends State<DocumentDetailScreen> {
  late DocumentModel _doc;

  @override
  void initState() {
    super.initState();
    _doc = widget.document;
  }

  void _handleEdit() async {
    final result = await Navigator.of(context).push<DocumentModel>(
      MaterialPageRoute(
        builder: (context) => DocumentFormScreen(document: _doc),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        _doc = result;
      });
      widget.onDocumentChanged?.call();
    }
  }

  void _handleDelete() {
    showDialog(
      context: context,
      builder: (dialogCtx) => DeleteConfirmationDialog(
        documentTitle: _doc.title,
        onConfirm: () {
          context.read<DocumentBloc>().add(
                DeleteDocumentEvent(
                  documentId: _doc.documentId,
                  documentTitle: _doc.title,
                ),
              );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Документ «${_doc.title}» видалено'),
              backgroundColor: AppColors.statusActive,
            ),
          );
          widget.onDocumentChanged?.call();
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> _openAttachmentPreview(AttachmentModel file) async {
    final url = file.downloadUrl;
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Файл «${file.fileName}» ще не має посилання у хмарному сховищі.'),
        ),
      );
      return;
    }

    if (file.isImage) {
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 760, maxHeight: 620),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        file.fileName,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: InteractiveViewer(
                    child: CachedNetworkImage(
                      imageUrl: url,
                      fit: BoxFit.contain,
                      placeholder: (context, _) =>
                          const Center(child: CircularProgressIndicator()),
                      errorWidget: (context, _, __) => const Center(
                        child: Icon(Icons.broken_image_outlined, size: 48),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      final uri = Uri.tryParse(url);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  Future<void> _downloadAttachment(AttachmentModel file) async {
    final url = file.downloadUrl;
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Посилання на файл відсутнє.'),
          backgroundColor: AppColors.statusExpired,
        ),
      );
      return;
    }

    if (kIsWeb) {
      final uri = Uri.tryParse(url);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
      return;
    }

    context.read<StorageBloc>().add(
          DownloadStorageFileEvent(
            fileName: file.fileName,
            downloadUrl: url,
          ),
        );
  }

  Widget _buildInfoRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 860;

    String expirySubtitle;
    if (_doc.expiryDate == null) {
      expirySubtitle = 'Документ не має обмеження за терміном дії';
    } else {
      final days = _doc.daysUntilExpiry ?? 0;
      if (days < 0) {
        expirySubtitle = 'Термін дії вичерпано ${-days} дн. тому';
      } else if (days == 0) {
        expirySubtitle = 'Термін дії закінчується сьогодні!';
      } else {
        expirySubtitle = 'Залишилось $days днів до закінчення';
      }
    }

    Widget infoCard = Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Основні реквізити',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark
                  ? AppColors.textPrimaryDark
                  : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(),
          _buildInfoRow('Категорія', _doc.categoryName, isDark),
          _buildInfoRow('Серія та номер',
              _doc.number?.isNotEmpty == true ? _doc.number! : '—', isDark),
          _buildInfoRow('Орган видачі',
              _doc.issuer?.isNotEmpty == true ? _doc.issuer! : '—', isDark),
          _buildInfoRow('Дата видачі', _doc.formattedIssueDate, isDark),
          _buildInfoRow('Дійсний до', _doc.formattedExpiryDate, isDark),
          _buildInfoRow('Нагадування за', '${_doc.reminderDays} днів', isDark),
          if (_doc.notes != null && _doc.notes!.isNotEmpty) ...[
            const Divider(),
            const SizedBox(height: 8),
            Text(
              'Нотатки',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondaryLight,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _doc.notes!,
              style: TextStyle(
                fontSize: 14,
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              ),
            ),
          ],
        ],
      ),
    );

    Widget attachmentsCard = Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Електронні копії (${_doc.attachments.length})',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const Icon(Icons.attach_file, color: AppColors.primary),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          if (_doc.attachments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'До цього документа ще не додано електронних копій (FR9)',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _doc.attachments.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final file = _doc.attachments[index];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () => _openAttachmentPreview(file),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      file.isPdf
                          ? Icons.picture_as_pdf_outlined
                          : Icons.image_outlined,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  title: Text(
                    file.fileName,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text(
                    '${file.formattedSize} • ${file.fileType}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.visibility_outlined, size: 20),
                        tooltip: 'Переглянути копію',
                        onPressed: () => _openAttachmentPreview(file),
                      ),
                      IconButton(
                        icon: const Icon(Icons.download_outlined, size: 20),
                        tooltip: 'Завантажити копію',
                        onPressed: () => _downloadAttachment(file),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );

    return BlocListener<StorageBloc, StorageState>(
      listener: (context, state) async {
        if (state is StorageDownloadSuccess) {
          final savedUri = await FilePicker.saveFile(
            dialogTitle: 'Зберегти копію документа',
            fileName: state.fileName,
            bytes: state.bytes,
          );
          if (!context.mounted) return;
          if (savedUri != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Файл збережено: ${savedUri.toString()}'),
                backgroundColor: AppColors.statusActive,
              ),
            );
          }
        } else if (state is StorageError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.statusExpired,
            ),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_doc.title),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Редагувати документ (FR5)',
              onPressed: _handleEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              tooltip: 'Видалити документ (FR7)',
              onPressed: _handleDelete,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.surfaceDark
                          : AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                      ),
                    ),
                    child: Row(
                      children: [
                        StatusBadge(status: _doc.status),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _doc.title,
                                style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                expirySubtitle,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                        CustomButton(
                          text: 'Редагувати',
                          icon: Icons.edit_outlined,
                          variant: ButtonVariant.primary,
                          height: 40,
                          onPressed: _handleEdit,
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red),
                          tooltip: 'Видалити',
                          onPressed: _handleDelete,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (isDesktop)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: infoCard),
                        const SizedBox(width: 24),
                        Expanded(flex: 2, child: attachmentsCard),
                      ],
                    )
                  else
                    Column(
                      children: [
                        infoCard,
                        const SizedBox(height: 20),
                        attachmentsCard,
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
