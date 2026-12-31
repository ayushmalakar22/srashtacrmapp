import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:srashtacrmapp/main.dart';
import 'package:srashtacrmapp/providers/auth_provider.dart';

void main() {
  testWidgets('tap or scroll outside a field closes the keyboard',
      (tester) async {
    await tester.pumpWidget(ChangeNotifierProvider(
        create: (_) => AuthProvider(), child: const SrashtaCrmApp()));
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    // the same app-wide builder and scroll behaviour around a plain form
    await tester.pumpWidget(MaterialApp(
      builder: app.builder,
      scrollBehavior: app.scrollBehavior,
      home: Scaffold(
        body: ListView(children: const [
          TextField(),
          SizedBox(height: 200, child: Text('empty')),
          SizedBox(height: 1000),
        ]),
      ),
    ));
    bool open() => tester.testTextInput.isVisible;

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(open(), isTrue);
    await tester.tap(find.text('empty'));
    await tester.pump();
    expect(open(), isFalse);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(open(), isTrue);
    await tester.drag(find.text('empty'), const Offset(0, -100));
    await tester.pump();
    expect(open(), isFalse);
  });
}
