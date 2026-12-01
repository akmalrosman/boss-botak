import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/order.dart';
import '../../state/cart_controller.dart';
import '../../state/catalog_controller.dart';
import '../screens/payment/duitnow_payment_screen.dart';
import '../screens/payment/fpx_payment_screen.dart';
import 'common.dart';

/// One-tap shortcuts so customers and the owner need fewer screens.

/// Opens the payment page for [order] straight away.
void openPayment(BuildContext context, Order order, [PaymentMethod? method]) {
  final m = method ?? order.paymentMethod;
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => m == PaymentMethod.duitnow
        ? DuitNowPaymentScreen(orderId: order.id)
        : FpxPaymentScreen(orderId: order.id),
  ));
}

/// Puts the items of a past order back into the cart (current prices, capped
/// by stock). Returns false if nothing could be added.
bool orderAgain(BuildContext context, Order order) {
  final catalog = context.read<CatalogController>();
  final cart = context.read<CartController>();
  var added = 0;
  var missing = 0;
  for (final item in order.items) {
    final product = catalog.byId(item.productId);
    if (product == null || !product.isActive || product.isOutOfStock) {
      missing++;
      continue;
    }
    if (cart.add(product, item.quantity) > 0) added++;
  }
  if (added == 0) {
    showSnack(context, 'These items are not available right now.', error: true);
    return false;
  }
  showSnack(
    context,
    missing == 0
        ? 'Added to your cart'
        : 'Added to your cart ($missing item${missing == 1 ? '' : 's'} not available)',
  );
  return true;
}

/// Short label for the owner's "move to next step" button.
String? nextStepLabel(OrderStatus status) => switch (status) {
      OrderStatus.pending => 'Confirm',
      OrderStatus.confirmed => 'Start preparing',
      OrderStatus.preparing => 'Mark ready',
      OrderStatus.ready => 'Complete',
      _ => null,
    };

/// Compact button for order cards that shows a spinner while working.
class QuickActionButton extends StatefulWidget {
  const QuickActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.primary = true,
  });

  final String label;
  final IconData icon;
  final Future<void> Function() onPressed;
  final bool primary;

  @override
  State<QuickActionButton> createState() => _QuickActionButtonState();
}

class _QuickActionButtonState extends State<QuickActionButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = (widget.primary ? FilledButton.styleFrom : OutlinedButton.styleFrom)(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      visualDensity: VisualDensity.compact,
    );
    final icon = _busy
        ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
        : Icon(widget.icon, size: 18);
    final onPressed = _busy ? null : _run;
    return widget.primary
        ? FilledButton.icon(style: style, onPressed: onPressed, icon: icon, label: Text(widget.label))
        : OutlinedButton.icon(
            style: style, onPressed: onPressed, icon: icon, label: Text(widget.label));
  }
}
