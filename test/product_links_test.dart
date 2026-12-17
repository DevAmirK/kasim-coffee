import 'package:final_project/blocs/cart_bloc.dart';
import 'package:final_project/data/product_api.dart';
import 'package:final_project/data/product_links.dart';
import 'package:final_project/models/product.dart';
import 'package:final_project/screens/menu_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'product links wait for login and retry, then open once per request',
    (tester) async {
      final links = ProductLinks.pending;
      links.receive(Uri.parse('narxoz://store/product/latte'));
      final opened = <String>[];
      var attempts = 0;
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => CartBloc(),
          child: MaterialApp(
            home: Scaffold(
              body: MenuScreen(
                onDrinkTap: (drink) => opened.add(drink.id),
                loadProducts: () async {
                  if (attempts++ == 0) throw const CatalogException('Offline');
                  return [
                    for (final name in ['latte', 'flat-white'])
                      Product.fromJson({
                        'id': name,
                        'title': name,
                        'price': 1200,
                      }),
                  ];
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(opened, isEmpty);
      await tester.tap(find.text('Retry Connection'));
      await tester.pumpAndSettle();
      expect(opened, ['latte']);
      links.receive(Uri.parse('narxoz://other/product/latte'));
      links.receive(Uri.parse('narxoz://store/product/flat-white'));
      expect(opened, ['latte', 'flat-white']);
      expect(links.value, isNull);
      await tester.enterText(find.byType(TextFormField), 'flat');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('latte'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('latte'), findsNothing);
    },
  );
}
