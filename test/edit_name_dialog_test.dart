import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tripmate/widgets/edit_name_dialog.dart';

void main() {
  testWidgets('save trimmed name and close dialog without lifecycle error', (
    tester,
  ) async {
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showDialog<String>(
                  context: context,
                  builder: (_) => const EditNameDialog(initialName: 'Omar'),
                );
              },
              child: const Text('Edit'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '  New Name  ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(result, 'New Name');
    expect(find.byType(EditNameDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
