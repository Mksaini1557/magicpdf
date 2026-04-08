import 'package:flutter_test/flutter_test.dart';

import 'package:magicpdf/main.dart';

void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ImageToPdfApp());
    expect(find.text('Image to PDF Converter'), findsOneWidget);
  });
}
