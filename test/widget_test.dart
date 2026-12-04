import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dockeeper/models/document_model.dart';
import 'package:dockeeper/core/widgets/status_badge.dart';

void main() {
  testWidgets('DocKeeper status badge and model calculation test', (WidgetTester tester) async {
    // Перевірка обчислення статусу документа
    final docExpiring = DocumentModel(
      documentId: 'doc_1',
      ownerId: 'usr_1',
      categoryId: 'cat_1',
      categoryName: 'Особисті',
      title: 'Паспорт',
      issueDate: DateTime.now().subtract(const Duration(days: 300)),
      expiryDate: DateTime.now().add(const Duration(days: 10)),
      reminderDays: 30,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    expect(docExpiring.status, DocumentStatus.expiring);

    await tester.pumpWidget(
      const MaterialApp(
        themeMode: ThemeMode.light,
        home: Scaffold(
          body: Center(
            child: StatusBadge(status: DocumentStatus.expiring),
          ),
        ),
      ),
    );

    expect(find.text('Спливає скоро'), findsOneWidget);
  });
}
