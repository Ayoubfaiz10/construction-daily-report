import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:construction_daily_report/main.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('Daily report screen renders header', (WidgetTester tester) async {
    await tester.pumpWidget(const ConstructionReportApp());
    await tester.pumpAndSettle();

    expect(find.text('Daily Report'), findsOneWidget);
    expect(find.text('Workers On Site'), findsOneWidget);
  });
}
