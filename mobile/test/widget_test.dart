import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ev_tashkent/main.dart';

void main() {
  testWidgets('EV TASHKENT app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: EvTashkentApp()));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('EV TASHKENT'), findsNothing);
  });
}
