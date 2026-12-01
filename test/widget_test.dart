import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:drms_employee_app/main.dart';
import 'package:drms_employee_app/ui/state/app_state.dart';

void main() {
  testWidgets('App router shows splash screen initially',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const DrmsEmployeeApp(),
      ),
    );

    // Only pump one frame — do not pumpAndSettle to avoid triggering timer
    await tester.pump();

    expect(find.text('DRMS'), findsOneWidget);
  });
}
