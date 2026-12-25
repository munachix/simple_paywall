import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simple_paywall/simple_paywall.dart';

ProductDetails product(String id, String price) =>
    ProductDetails(id: id, title: id, description: '', price: price, rawPrice: 1, currencyCode: 'USD');

PurchaseDetails purchase(String id, PurchaseStatus status) => PurchaseDetails(
      productID: id,
      verificationData: PurchaseVerificationData(localVerificationData: '', serverVerificationData: '', source: 'test'),
      transactionDate: null,
      status: status,
    );

class FakeStore implements PaywallStore {
  final stream = StreamController<List<PurchaseDetails>>();
  Set<String>? mine;
  bool opens = true;
  final bought = <String>[];

  @override
  Future<bool> isAvailable() async => true;
  @override
  Stream<List<PurchaseDetails>> get purchases => stream.stream;
  @override
  Future<Set<String>?> owned() async => mine;
  @override
  Future<List<ProductDetails>> products(Set<String> ids) async => [product('month', r'$2'), product('year', r'$15')];
  @override
  Future<bool> buy(ProductDetails p) async {
    bought.add(p.id);
    return opens;
  }

  @override
  Future<void> complete(PurchaseDetails p) async {}
  @override
  Future<void> restore() async {}
}

void main() {
  late FakeStore store;
  PaywallController make() => PaywallController(productIds: {'month', 'year'}, store: store);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = FakeStore();
  });

  test('a purchase unlocks and is remembered', () async {
    final c = make();
    await c.start();
    expect(c.entitled.value, isFalse);
    store.stream.add([purchase('year', PurchaseStatus.purchased)]);
    await pumpEventQueue();
    expect(c.entitled.value, isTrue);
    expect((await SharedPreferences.getInstance()).getBool('simple_paywall.entitled'), isTrue);
  });

  test('a lapsed subscription locks again, an unknown answer does not', () async {
    SharedPreferences.setMockInitialValues({'simple_paywall.entitled': true});
    store.mine = null;
    final offline = make();
    await offline.start();
    expect(offline.entitled.value, isTrue);
    store = FakeStore()..mine = {};
    final lapsed = make();
    await lapsed.start();
    expect(lapsed.entitled.value, isFalse);
  });

  test('failures give the button back with a message', () async {
    final c = make();
    await c.start();
    store.opens = false;
    await c.buy(product('month', r'$2'));
    expect(c.busy.value, isFalse);
    expect(c.error.value, c.notOpenedMessage);
    store.opens = true;
    await c.buy(product('month', r'$2'));
    expect(c.busy.value, isTrue);
    store.stream.add([purchase('', PurchaseStatus.canceled)]);
    await pumpEventQueue();
    expect(c.busy.value, isFalse);
    c.dispose();
  });

  testWidgets('the first plan is selected and tapping another changes what is bought', (tester) async {
    final c = make();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PaywallPlans(
          controller: c,
          plans: const [PaywallPlan(id: 'year', title: 'Yearly'), PaywallPlan(id: 'month', title: 'Monthly')],
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text(r'Continue · $15'), findsOneWidget);
    await tester.tap(find.text('Monthly'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(r'Continue · $2'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(store.bought, ['month']);
    c.dispose();
  });
}
