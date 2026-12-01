import 'package:boss_botak/app.dart';
import 'package:boss_botak/config/features.dart';
import 'package:boss_botak/data/demo_backend.dart';
import 'package:boss_botak/ui/widgets/common.dart';
import 'package:boss_botak/data/local_cache.dart';
import 'package:boss_botak/data/demo_seed.dart';
import 'package:boss_botak/models/order.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(400, 860),
  Future<void> Function(DemoBackend backend)? setup,
}) async {
  SharedPreferences.setMockInitialValues({});
  final cache = LocalCache(await SharedPreferences.getInstance());
  final backend = DemoBackend(cache);
  if (setup != null) await tester.runAsync(() => setup(backend));
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(BossBotakApp(backend: backend, cache: cache));
  await tester.pumpAndSettle();
}

Future<void> _signInAs(WidgetTester tester, String button) async {
  await tester.ensureVisible(find.text(button));
  await tester.pumpAndSettle();
  await tester.tap(find.text(button));
  await _settle(tester);
  await _settle(tester);
}

/// The demo customer places one DuitNow pickup order (optionally cancelled).
Future<void> Function(DemoBackend) _customerOrder({bool cancel = false}) => (b) async {
      await b.signIn(email: DemoSeed.customerEmail, password: DemoSeed.customerPassword);
      final o = await b.placeOrder(const OrderDraft(
        lines: {'p_otak': 2},
        fulfilment: Fulfilment.pickup,
        paymentMethod: PaymentMethod.duitnow,
      ));
      if (cancel) await b.updateOrderStatus(o.id, OrderStatus.cancelled);
      await b.signOut();
    };

/// Demo backend adds a small artificial delay - let it finish.
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 600)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows sign-in screen with demo shortcuts', (tester) async {
    await _pumpApp(tester);
    expect(find.text('Boss Botak'), findsWidgets);
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Boss (owner)'), findsOneWidget);
  });

  testWidgets('validates the sign-in form', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('customer can browse and add a product to the cart', (tester) async {
    await _pumpApp(tester);
    await tester.ensureVisible(find.text('Customer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customer'));
    await _settle(tester);
    await _settle(tester);

    expect(find.text('Hi, Aisyah!'), findsOneWidget);
    expect(find.text('Our menu'), findsOneWidget);
    await tester.scrollUntilVisible(find.byTooltip('Add Otak-Otak Ikan Original to cart'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byTooltip('Add Otak-Otak Ikan Original to cart'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Otak-Otak Ikan Original to cart'));
    await tester.pumpAndSettle();
    // The + button turns into a quantity control and the floating cart bar appears.
    expect(find.text('1 item'), findsOneWidget);
    expect(find.text('View cart'), findsOneWidget);

    // Typing a quantity instead of tapping + many times.
    await tester.tap(find.byTooltip('Type a quantity'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '3');
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();
    expect(find.text('3 items'), findsOneWidget);

    await tester.tap(find.text('View cart'));
    await tester.pumpAndSettle();
    expect(find.text('My cart'), findsOneWidget);
    expect(find.text('Place order'), findsOneWidget);
  });

  testWidgets('product page shows a compact add-to-cart bar', (tester) async {
    await _pumpApp(tester);
    await tester.ensureVisible(find.text('Customer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customer'));
    await _settle(tester);
    await _settle(tester);
    await tester.scrollUntilVisible(find.text('10 pcs / pack'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('10 pcs / pack'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 pcs / pack'));
    await tester.pumpAndSettle();

    expect(find.text('Buy now · RM12.00'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('About this product'), findsOneWidget);
    // Regression: the quantity control must not stretch to fill the screen.
    expect(tester.getSize(find.byType(QuantityStepper)).height, lessThan(60));

    // Buy now: one tap adds the item and opens the cart.
    await tester.tap(find.text('Buy now · RM12.00'));
    await tester.pumpAndSettle();
    expect(find.text('My cart'), findsOneWidget);
    expect(find.text('Place order'), findsOneWidget);
  });

  testWidgets('customer can pay an unpaid order straight from My Orders', (tester) async {
    await _pumpApp(tester, setup: _customerOrder());
    await _signInAs(tester, 'Customer');
    await tester.tap(find.text('Orders'));
    await _settle(tester);
    await tester.tap(find.text('Pay now').first);
    await tester.pumpAndSettle();
    expect(find.text('Pay with DuitNow QR'), findsOneWidget);
    expect(find.text('Upload receipt screenshot'), findsOneWidget);
  });

  testWidgets('order again refills the cart in one tap', (tester) async {
    await _pumpApp(tester, setup: _customerOrder(cancel: true));
    await _signInAs(tester, 'Customer');
    await tester.tap(find.text('Orders'));
    await _settle(tester);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Order again').first);
    await tester.pumpAndSettle();
    expect(find.text('My cart'), findsOneWidget);
    expect(find.textContaining('items'), findsWidgets);
  });

  testWidgets('owner confirms a new order straight from the list', (tester) async {
    await _pumpApp(tester, setup: _customerOrder());
    await _signInAs(tester, 'Boss (owner)');
    await tester.pump(const Duration(seconds: 8)); // let the low-stock alert go
    await tester.pumpAndSettle();
    await tester.tap(find.text('Orders').last);
    await _settle(tester);
    expect(find.text('Confirm').first, findsOneWidget);
    await tester.tap(find.text('Confirm').first);
    await _settle(tester);
    expect(find.textContaining(': Confirmed'), findsOneWidget);
  });

  testWidgets('pepes ayam shows RM0.50 per piece in the shop', (tester) async {
    await _pumpApp(tester);
    await tester.ensureVisible(find.text('Customer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customer'));
    await _settle(tester);
    await _settle(tester);
    await tester.scrollUntilVisible(find.text('RM0.50'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('RM0.50'), findsOneWidget);
    expect(find.text('1 pc'), findsOneWidget);
  });

  testWidgets('owner can sign out from the drawer', (tester) async {
    await _pumpApp(tester);
    await tester.ensureVisible(find.text('Boss (owner)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Boss (owner)'));
    await _settle(tester);
    await _settle(tester);

    await tester.tap(find.byTooltip('Open navigation menu').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await _settle(tester);

    expect(find.text('Boss (owner)'), findsOneWidget); // back on the sign-in screen
    expect(find.text('Profit & loss'), findsNothing);
  });

  testWidgets('owner can sign out from Profile & settings', (tester) async {
    await _pumpApp(tester);
    await tester.ensureVisible(find.text('Boss (owner)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Boss (owner)'));
    await _settle(tester);
    await _settle(tester);

    await tester.tap(find.byTooltip('Open navigation menu').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile & settings'));
    await tester.pumpAndSettle();
    // Let the start-up low-stock SnackBar disappear first (it overlaps the bottom).
    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await _settle(tester);

    expect(find.text('Boss (owner)'), findsOneWidget);
  });

  testWidgets('owner sees the financial dashboard (landscape uses rail)', (tester) async {
    await _pumpApp(tester, size: const Size(1000, 700));
    await tester.tap(find.text('Boss (owner)'));
    await _settle(tester);
    await _settle(tester);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Profit & loss'), findsOneWidget);
    // Must not call it "net" profit while expenses are not being tracked.
    expect(find.text('Net profit'), Features.expenses ? findsWidgets : findsNothing);
    expect(find.text('Gross profit'), findsWidgets);
  });
}
