
import 'package:flutter_test/flutter_test.dart';
import 'package:rpl_keamanan/main.dart';

void main() {
  testWidgets('Aplikasi berhasil dijalankan', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(MyApp), findsOneWidget);
  });
}
