import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mong/main.dart';

void main() {
  testWidgets('MongApp smoke test — renders without crashing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MongApp()));
    // The first screen shown is the PermissionScreen with a CTA button.
    expect(find.text('Grant Photo Access'), findsOneWidget);
  });
}
