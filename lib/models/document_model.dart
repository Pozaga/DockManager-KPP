import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/utils/firestore_utils.dart';
import '../core/widgets/status_badge.dart';

/// Модель прикріпленого файлу (електронної копії).
class AttachmentModel {
  final String attachmentId;
  final String documentId;
  final String fileName;
  final String fileType; // 'PDF', 'JPG', 'PNG'
  final int sizeBytes;
  final String storagePath;
  final String? downloadUrl;
  final DateTime uploadedAt;

  const AttachmentModel({
    required this.attachmentId,
    this.documentId = '',
    required this.fileName,
    required this.fileType,
    required this.sizeBytes,
    required this.storagePath,
    this.downloadUrl,
    required this.uploadedAt,
  });

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} КБ';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} МБ';
  }

  bool get isImage =>
      fileType.toUpperCase() == 'JPG' ||
      fileType.toUpperCase() == 'JPEG' ||
      fileType.toUpperCase() == 'PNG';

  bool get isPdf => fileType.toUpperCase() == 'PDF';

  AttachmentModel copyWith({
    String? documentId,
    String? storagePath,
    String? downloadUrl,
  }) {
    return AttachmentModel(
      attachmentId: attachmentId,
      documentId: documentId ?? this.documentId,
      fileName: fileName,
      fileType: fileType,
      sizeBytes: sizeBytes,
      storagePath: storagePath ?? this.storagePath,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      uploadedAt: uploadedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'attachmentId': attachmentId,
        'documentId': documentId,
        'fileName': fileName,
        'fileType': fileType,
        'sizeBytes': sizeBytes,
        'storagePath': storagePath,
        'downloadUrl': downloadUrl,
        'uploadedAt': uploadedAt.toIso8601String(),
      };

  Map<String, dynamic> toFirestore() => {
        'attachmentId': attachmentId,
        'documentId': documentId,
        'fileName': fileName,
        'fileType': fileType,
        'sizeBytes': sizeBytes,
        'storagePath': storagePath,
        'downloadUrl': downloadUrl,
        'uploadedAt': Timestamp.fromDate(uploadedAt),
      };

  factory AttachmentModel.fromJson(Map<String, dynamic> json) =>
      AttachmentModel(
        attachmentId: json['attachmentId'] as String,
        documentId: (json['documentId'] as String?) ?? '',
        fileName: json['fileName'] as String,
        fileType: json['fileType'] as String,
        sizeBytes: json['sizeBytes'] as int,
        storagePath: json['storagePath'] as String,
        downloadUrl: json['downloadUrl'] as String?,
        uploadedAt: FirestoreUtils.parseDateTime(json['uploadedAt']),
      );

  factory AttachmentModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return AttachmentModel(
      attachmentId: (data['attachmentId'] as String?) ?? doc.id,
      documentId: (data['documentId'] as String?) ?? '',
      fileName: (data['fileName'] as String?) ?? 'file',
      fileType: (data['fileType'] as String?) ?? 'PDF',
      sizeBytes: (data['sizeBytes'] as int?) ?? 0,
      storagePath: (data['storagePath'] as String?) ?? '',
      downloadUrl: data['downloadUrl'] as String?,
      uploadedAt: FirestoreUtils.parseDateTime(data['uploadedAt']),
    );
  }
}

/// Модель документа (Document).
class DocumentModel {
  final String documentId;
  final String ownerId;
  final String categoryId;
  final String categoryName;
  final String title;
  final String? number;
  final String? issuer;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final int reminderDays;
  final String? notes;
  final List<AttachmentModel> attachments;
  final DateTime createdAt;
  final DateTime updatedAt;

  const DocumentModel({
    required this.documentId,
    required this.ownerId,
    required this.categoryId,
    required this.categoryName,
    required this.title,
    this.number,
    this.issuer,
    this.issueDate,
    this.expiryDate,
    this.reminderDays = 30,
    this.notes,
    this.attachments = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPermanent => expiryDate == null;

  /// Автоматичне обчислення статусу згідно з FR4 специфікації:
  /// - немає дати закінчення -> Безстроковий
  /// - залишилось більше reminderDays -> Дійсний
  /// - залишилось від 0 до reminderDays -> Спливає скоро
  /// - дата минула -> Прострочений
  DocumentStatus get status {
    if (expiryDate == null) {
      return DocumentStatus.permanent;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry =
        DateTime(expiryDate!.year, expiryDate!.month, expiryDate!.day);

    final diff = expiry.difference(today).inDays;

    if (diff < 0) {
      return DocumentStatus.expired;
    } else if (diff <= reminderDays) {
      return DocumentStatus.expiring;
    } else {
      return DocumentStatus.active;
    }
  }

  /// Кількість днів до закінчення або після закінчення
  int? get daysUntilExpiry {
    if (expiryDate == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final expiry =
        DateTime(expiryDate!.year, expiryDate!.month, expiryDate!.day);
    return expiry.difference(today).inDays;
  }

  String get formattedExpiryDate {
    if (expiryDate == null) return 'Безстроковий';
    final d = expiryDate!.day.toString().padLeft(2, '0');
    final m = expiryDate!.month.toString().padLeft(2, '0');
    final y = expiryDate!.year.toString();
    return '$d.$m.$y';
  }

  String get formattedIssueDate {
    if (issueDate == null) return '-';
    final d = issueDate!.day.toString().padLeft(2, '0');
    final m = issueDate!.month.toString().padLeft(2, '0');
    final y = issueDate!.year.toString();
    return '$d.$m.$y';
  }

  DocumentModel copyWith({
    String? ownerId,
    String? categoryId,
    String? categoryName,
    String? title,
    String? number,
    String? issuer,
    DateTime? issueDate,
    DateTime? expiryDate,
    bool clearExpiryDate = false,
    bool clearIssueDate = false,
    int? reminderDays,
    String? notes,
    List<AttachmentModel>? attachments,
    DateTime? updatedAt,
  }) {
    return DocumentModel(
      documentId: documentId,
      ownerId: ownerId ?? this.ownerId,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      title: title ?? this.title,
      number: number ?? this.number,
      issuer: issuer ?? this.issuer,
      issueDate: clearIssueDate ? null : (issueDate ?? this.issueDate),
      expiryDate: clearExpiryDate ? null : (expiryDate ?? this.expiryDate),
      reminderDays: reminderDays ?? this.reminderDays,
      notes: notes ?? this.notes,
      attachments: attachments ?? this.attachments,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'documentId': documentId,
        'ownerId': ownerId,
        'categoryId': categoryId,
        'categoryName': categoryName,
        'title': title,
        'number': number,
        'issuer': issuer,
        'issueDate': issueDate?.toIso8601String(),
        'expiryDate': expiryDate?.toIso8601String(),
        'reminderDays': reminderDays,
        'notes': notes,
        'attachments': attachments.map((a) => a.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  Map<String, dynamic> toFirestore() => {
        'documentId': documentId,
        'ownerId': ownerId,
        'categoryId': categoryId,
        'categoryName': categoryName,
        'title': title,
        'number': number,
        'issuer': issuer,
        'issueDate': issueDate != null ? Timestamp.fromDate(issueDate!) : null,
        'expiryDate':
            expiryDate != null ? Timestamp.fromDate(expiryDate!) : null,
        'reminderDays': reminderDays,
        'notes': notes,
        'attachments': attachments.map((a) => a.toFirestore()).toList(),
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  factory DocumentModel.fromJson(Map<String, dynamic> json) => DocumentModel(
        documentId: json['documentId'] as String,
        ownerId: json['ownerId'] as String,
        categoryId: json['categoryId'] as String,
        categoryName: json['categoryName'] as String,
        title: json['title'] as String,
        number: json['number'] as String?,
        issuer: json['issuer'] as String?,
        issueDate: FirestoreUtils.parseNullableDateTime(json['issueDate']),
        expiryDate: FirestoreUtils.parseNullableDateTime(json['expiryDate']),
        reminderDays: json['reminderDays'] as int? ?? 30,
        notes: json['notes'] as String?,
        attachments: (json['attachments'] as List<dynamic>?)
                ?.map((a) =>
                    AttachmentModel.fromJson(a as Map<String, dynamic>))
                .toList() ??
            const [],
        createdAt: FirestoreUtils.parseDateTime(json['createdAt']),
        updatedAt: FirestoreUtils.parseDateTime(json['updatedAt']),
      );

  factory DocumentModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    List<AttachmentModel>? subcollectionAttachments,
  }) {
    final data = doc.data() ?? <String, dynamic>{};
    final inlineAttachments = (data['attachments'] as List<dynamic>?)
            ?.map((a) => AttachmentModel.fromJson(a as Map<String, dynamic>))
            .toList() ??
        const <AttachmentModel>[];

    return DocumentModel(
      documentId: (data['documentId'] as String?) ?? doc.id,
      ownerId: (data['ownerId'] as String?) ?? '',
      categoryId: (data['categoryId'] as String?) ?? '',
      categoryName: (data['categoryName'] as String?) ?? 'Інше',
      title: (data['title'] as String?) ?? 'Без назви',
      number: data['number'] as String?,
      issuer: data['issuer'] as String?,
      issueDate: FirestoreUtils.parseNullableDateTime(data['issueDate']),
      expiryDate: FirestoreUtils.parseNullableDateTime(data['expiryDate']),
      reminderDays: (data['reminderDays'] as int?) ?? 30,
      notes: data['notes'] as String?,
      attachments: subcollectionAttachments ?? inlineAttachments,
      createdAt: FirestoreUtils.parseDateTime(data['createdAt']),
      updatedAt: FirestoreUtils.parseDateTime(data['updatedAt']),
    );
  }
}
