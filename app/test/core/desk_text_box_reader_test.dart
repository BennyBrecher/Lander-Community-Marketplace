import 'package:flutter/cupertino.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lcm/core/theme/app_tokens.dart';
import 'package:lcm/core/widgets/dashboard/dashboard_desktop_parts.dart';

/// A button that appears in a [DeskTextBox] while someone types (the search box's cross) must not change what a
/// screen reader has around the box. In a browser that change took the keyboard out of the box in the middle of a
/// word: "lamp" arrived as "amp".
void main() {
  testWidgets('a button appearing in the box leaves the box and what is around it as they were', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle reader = tester.ensureSemantics();
    final TextEditingController typed = TextEditingController();
    addTearDown(typed.dispose);
    await tester.pumpWidget(
      CupertinoApp(
        home: Center(
          child: Semantics(
            container: true,
            child: ListenableBuilder(
              listenable: typed,
              builder: (BuildContext context, Widget? _) => DeskTextBox(
                controller: typed,
                placeholder: 'Search listings',
                trailing: typed.text.isEmpty
                    ? null
                    : DeskIconButton(icon: AppIcons.close, label: 'Close search', onTap: () {}),
              ),
            ),
          ),
        ),
      ),
    );

    SemanticsNode box() => tester.getSemantics(find.byType(EditableText));
    final int boxBefore = box().id;
    final int aroundBefore = box().parent!.id;

    await tester.enterText(find.byType(EditableText), 'l');
    await tester.pumpAndSettle();

    expect(box().id, boxBefore, reason: 'the box is the same entry');
    expect(box().parent!.id, aroundBefore, reason: 'in the same place');
    expect(box().parent!.flagsCollection.isButton, isFalse, reason: 'what is around it did not become the button');
    expect(find.bySemanticsLabel('Close search'), findsOneWidget);
    reader.dispose();
  });
}
