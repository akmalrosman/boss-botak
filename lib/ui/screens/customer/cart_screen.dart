import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/shop_config.dart';
import '../../../core/format.dart';
import '../../../core/pricing.dart';
import '../../../core/theme.dart';
import '../../../core/validators.dart';
import '../../../data/backend.dart';
import '../../../data/local_cache.dart';
import '../../../models/cart_item.dart';
import '../../../models/order.dart';
import '../../../services/location_service.dart';
import '../../../state/cart_controller.dart';
import '../../../state/catalog_controller.dart';
import '../../../state/orders_controller.dart';
import '../../../state/session_controller.dart';
import '../../widgets/adaptive_nav.dart';
import '../../widgets/address_picker.dart';
import '../../widgets/common.dart';
import '../../widgets/product_image.dart';
import '../shared/order_detail_screen.dart';

/// Screen 4 - Cart & checkout.
///
/// In [saleMode] the owner records a WhatsApp / walk-in sale for a customer.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key, this.saleMode = false});

  final bool saleMode;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _formKey = GlobalKey<FormState>();
  final _notes = TextEditingController();
  final _customerName = TextEditingController();
  final _customerPhone = TextEditingController();

  Fulfilment _fulfilment = Fulfilment.pickup;
  PaymentMethod _payment = PaymentMethod.duitnow;
  OrderSource _source = OrderSource.whatsapp;
  bool _alreadyPaid = false;
  GeoPlace? _place;
  late DateTime _date = _defaultDate();

  static DateTime _defaultDate() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1);
  }

  @override
  void initState() {
    super.initState();
    final user = context.read<SessionController>().user;
    if (!widget.saleMode && user != null && user.hasLocation && user.address.isNotEmpty) {
      _place = GeoPlace(address: user.address, lat: user.lat!, lng: user.lng!);
    }
    if (widget.saleMode) _date = DateTime.now();
    // Start with the customer's choices from their last order.
    if (!widget.saleMode && user != null) {
      final prefs = context.read<LocalCache>().loadCheckoutPrefs(user.id);
      _fulfilment = Fulfilment.parse(prefs['fulfilment']);
      if (prefs['payment'] != null) _payment = PaymentMethod.parse(prefs['payment']);
    }
  }

  @override
  void dispose() {
    _notes.dispose();
    _customerName.dispose();
    _customerPhone.dispose();
    super.dispose();
  }

  double? get _distanceKm => _place == null
      ? null
      : haversineKm(ShopConfig.shopLat, ShopConfig.shopLng, _place!.lat, _place!.lng);

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 60)),
      helpText: _fulfilment == Fulfilment.pickup ? 'Pickup date' : 'Delivery date',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _placeOrder(CartController cart) async {
    if (!_formKey.currentState!.validate()) {
      showSnack(context, 'Please complete the highlighted fields.', error: true);
      return;
    }
    final delivery = _fulfilment == Fulfilment.delivery;
    if (delivery && _place == null) {
      showSnack(context, 'Please set a delivery address.', error: true);
      return;
    }
    if (delivery && !PricingPolicy.isDeliverable(_distanceKm!)) {
      showSnack(context, 'This address is outside our delivery area. Choose self pickup.',
          error: true);
      return;
    }

    final draft = OrderDraft(
      lines: {for (final i in cart.items) i.product.id: i.quantity},
      fulfilment: _fulfilment,
      paymentMethod: _payment,
      address: delivery ? _place!.address : '',
      lat: delivery ? _place!.lat : null,
      lng: delivery ? _place!.lng : null,
      scheduledFor: _date,
      notes: _notes.text.trim(),
      customerName: widget.saleMode ? _customerName.text.trim() : null,
      customerPhone: widget.saleMode ? _customerPhone.text.trim() : null,
      source: widget.saleMode ? _source : OrderSource.app,
      markPaid: widget.saleMode && _alreadyPaid,
    );

    final navigator = Navigator.of(context);
    final shellNav = widget.saleMode ? null : context.read<ShellNavigator>();
    final catalog = context.read<CatalogController>();
    final cache = context.read<LocalCache>();
    final userId = context.read<SessionController>().user?.id;
    try {
      final order = await context.read<OrdersController>().place(draft);
      if (!widget.saleMode && userId != null) {
        cache.saveCheckoutPrefs(userId, {'fulfilment': _fulfilment.name, 'payment': _payment.name});
      }
      cart.clear();
      catalog.refresh(); // stock levels changed
      if (!mounted) return;
      showSnack(context, 'Order ${order.code} placed!');
      _notes.clear();
      _customerName.clear();
      _customerPhone.clear();
      if (widget.saleMode) {
        navigator.popUntil((r) => r.isFirst);
      } else {
        shellNav!.go(2);
      }
      navigator.push(MaterialPageRoute(
        builder: (_) => OrderDetailScreen(orderId: order.id, openPayment: !widget.saleMode),
      ));
    } on AppException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final title = widget.saleMode ? 'New sale' : 'My cart';

    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: EmptyState(
          icon: Icons.shopping_bag_outlined,
          title: 'Your cart is empty',
          message: 'Browse our otak-otak and pepes and add something tasty.',
          action: FilledButton.icon(
            onPressed: () => widget.saleMode
                ? Navigator.pop(context)
                : context.read<ShellNavigator>().go(0),
            icon: const Icon(Icons.storefront_outlined),
            label: const Text('Browse menu'),
          ),
        ),
      );
    }

    final delivery = _fulfilment == Fulfilment.delivery;
    final km = _distanceKm;
    final totals = PricingPolicy.totals(
      subtotal: cart.subtotal,
      delivery: delivery && km != null,
      distanceKm: km ?? 0,
    );

    final items = _Section(
      icon: Icons.shopping_bag_outlined,
      title: 'Your items',
      trailing: TextButton(
        onPressed: () async {
          if (await confirmDialog(context,
              title: 'Clear cart?',
              message: 'Remove all items from the cart?',
              confirmLabel: 'Clear',
              destructive: true)) {
            cart.clear();
          }
        },
        child: const Text('Clear'),
      ),
      child: _CartItems(cart: cart),
    );
    final checkout = _buildCheckout(context, cart, totals);

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title),
          Text('${cart.count} ${cart.count == 1 ? 'item' : 'items'}',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ]),
      ),
      body: Form(
        key: _formKey,
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [items])),
                  SizedBox(
                    width: 460,
                    child: ListView(padding: const EdgeInsets.all(16), children: [checkout]),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [ContentWidth(child: Column(children: [items, checkout]))],
              ),
      ),
      bottomNavigationBar: _CheckoutBar(
        total: totals.total,
        note: delivery && km == null ? 'Delivery fee after address' : null,
        label: widget.saleMode ? 'Record sale' : 'Place order',
        onPressed: () => _placeOrder(cart),
      ),
    );
  }

  Widget _buildCheckout(BuildContext context, CartController cart, OrderTotals totals) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final delivery = _fulfilment == Fulfilment.delivery;
    final km = _distanceKm;
    final deliverable = km == null || PricingPolicy.isDeliverable(km);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.saleMode)
          _Section(
            icon: Icons.person_outline,
            title: 'Customer',
            child: Column(children: [
              TextFormField(
                controller: _customerName,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                    labelText: 'Customer name', prefixIcon: Icon(Icons.person_outline)),
                validator: (v) => Validators.required(v, 'Customer name'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _customerPhone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    labelText: 'Phone (optional)', prefixIcon: Icon(Icons.phone_outlined)),
                validator: (v) => (v == null || v.trim().isEmpty) ? null : Validators.phone(v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<OrderSource>(
                  segments: const [
                    ButtonSegment(
                        value: OrderSource.whatsapp,
                        label: Text('WhatsApp'),
                        icon: Icon(Icons.chat_outlined)),
                    ButtonSegment(
                        value: OrderSource.walkIn,
                        label: Text('Walk-in'),
                        icon: Icon(Icons.directions_walk)),
                  ],
                  selected: {_source},
                  onSelectionChanged: (s) => setState(() => _source = s.first),
                ),
              ),
            ]),
          ),
        _Section(
          icon: Icons.local_shipping_outlined,
          title: 'Pickup or delivery',
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              for (final f in Fulfilment.values) ...[
                Expanded(
                  child: _ChoiceTile(
                    selected: _fulfilment == f,
                    icon: f.icon,
                    title: f == Fulfilment.pickup ? 'Pickup' : 'Delivery',
                    subtitle: f == Fulfilment.pickup
                        ? 'Free'
                        : 'From ${rm(PricingPolicy.baseDeliveryFee)}',
                    onTap: () => setState(() => _fulfilment = f),
                  ),
                ),
                if (f != Fulfilment.values.last) const SizedBox(width: 10),
              ],
            ]),
            const SizedBox(height: 12),
            if (delivery) ...[
              AddressPicker(value: _place, onChanged: (p) => setState(() => _place = p)),
              if (km != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      deliverable
                          ? 'Distance from our kitchen: ${km.toStringAsFixed(1)} km'
                          : 'Sorry, ${km.toStringAsFixed(1)} km is outside our '
                              '${PricingPolicy.maxDeliveryKm.round()} km delivery area. '
                              'Please choose pickup.',
                      style:
                          TextStyle(color: deliverable ? scheme.onSurfaceVariant : scheme.error),
                    ),
                  ),
                ),
            ] else
              const _InfoRow(
                icon: Icons.storefront_outlined,
                title: 'Pickup at Boss Botak kitchen',
                subtitle: '${ShopConfig.shopAddress} · we will WhatsApp you the exact location',
              ),
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.event_outlined,
              title: delivery ? 'Delivery date' : 'Pickup date',
              subtitle: formatDate(_date),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: _pickDate,
            ),
          ]),
        ),
        _Section(
          icon: Icons.payments_outlined,
          title: 'Payment method',
          child: Column(children: [
            for (final m in PaymentMethod.values) ...[
              _PaymentTile(
                method: m,
                selected: _payment == m,
                onTap: () => setState(() => _payment = m),
              ),
              if (m != PaymentMethod.values.last) const SizedBox(height: 10),
            ],
            if (widget.saleMode)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _alreadyPaid,
                onChanged: (v) => setState(() => _alreadyPaid = v),
                title: const Text('Customer has already paid'),
              ),
          ]),
        ),
        _Section(
          icon: Icons.sticky_note_2_outlined,
          title: 'Note for Boss',
          child: TextFormField(
            controller: _notes,
            maxLines: 2,
            maxLength: 300,
            decoration: const InputDecoration(
              hintText: 'e.g. Untuk open house hari Sabtu, nak ambil pukul 3 petang',
            ),
          ),
        ),
        _Section(
          icon: Icons.receipt_long_outlined,
          title: 'Order summary',
          child: Column(children: [
            _line(context, 'Subtotal', rm(totals.subtotal)),
            if (totals.discount > 0)
              _line(context, 'Open House discount (5%)', '- ${rm(totals.discount)}',
                  color: scheme.primary),
            if (delivery)
              _line(
                context,
                'Delivery fee',
                km == null
                    ? 'Set address'
                    : (totals.deliveryFee == 0 ? 'FREE' : rm(totals.deliveryFee)),
              ),
            const Divider(height: 24),
            _line(context, 'Total', rm(totals.total), bold: true),
            ..._upsellHints(context, cart.subtotal, delivery),
          ]),
        ),
      ],
    );
  }

  List<Widget> _upsellHints(BuildContext context, double subtotal, bool delivery) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant);
    final hints = <String>[];
    if (delivery && subtotal < PricingPolicy.freeDeliveryThreshold) {
      hints.add('Add ${rm(PricingPolicy.freeDeliveryThreshold - subtotal)} more for FREE delivery.');
    }
    if (subtotal < PricingPolicy.bulkDiscountThreshold &&
        subtotal >= PricingPolicy.bulkDiscountThreshold * 0.6) {
      hints.add('Add ${rm(PricingPolicy.bulkDiscountThreshold - subtotal)} more for 5% off.');
    }
    return [
      for (final h in hints)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            const Icon(Icons.local_offer_outlined, size: 16),
            const SizedBox(width: 6),
            Expanded(child: Text(h, style: style)),
          ]),
        ),
    ];
  }

  Widget _line(BuildContext context, String label, String value, {bool bold = false, Color? color}) {
    final style = bold
        ? Theme.of(context).textTheme.titleLarge
        : Theme.of(context).textTheme.bodyLarge?.copyWith(color: color);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class _CartItems extends StatelessWidget {
  const _CartItems({required this.cart});
  final CartController cart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = cart.items;
    return Column(
      children: [
        for (final (index, item) in items.indexed) ...[
          Dismissible(
            key: ValueKey(item.product.id),
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
            ),
            onDismissed: (_) => _remove(context, item, index),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox.square(
                      dimension: 64,
                      child: ProductImage(
                          imageUrl: item.product.imageUrl,
                          semanticLabel: 'Photo of ${item.product.name}'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.product.name,
                            style: theme.textTheme.titleSmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        Text('${rm(item.product.price)} · ${item.product.unit}',
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant)),
                        const SizedBox(height: 4),
                        Text(rm(item.lineTotal),
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  QuantityStepper(
                    value: item.quantity,
                    max: item.product.stock,
                    dense: true,
                    label: 'Quantity of ${item.product.name}',
                    onChanged: (v) => v == 0
                        ? _remove(context, item, index)
                        : cart.setQuantity(item.product, v),
                  ),
                ],
              ),
            ),
          ),
          if (index != items.length - 1) const Divider(height: 8),
        ],
        const SizedBox(height: 4),
        Text('Tip: swipe left to remove · tap the number to type a quantity',
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
      ],
    );
  }

  void _remove(BuildContext context, CartItem item, int index) {
    cart.remove(item.product.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Removed ${item.product.name}'),
        persist: false,
        action: SnackBarAction(label: 'Undo', onPressed: () => cart.restore(item, index)),
      ));
  }
}

/// White rounded card with an icon + title header.
class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.child, this.trailing});
  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(Radii.card),
        boxShadow: softShadow(context, strength: 0.8),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(icon, size: 20, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.titleMedium),
            ),
          ),
          ?trailing,
        ]),
        const SizedBox(height: 10),
        child,
      ]),
    );
  }
}

/// Big tappable option (pickup / delivery).
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? scheme.primary.withValues(alpha: 0.08) : null,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(children: [
            Icon(icon, color: selected ? scheme.primary : scheme.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: theme.textTheme.titleSmall),
                Text(subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
              ]),
            ),
            if (selected) Icon(Icons.check_circle, color: scheme.primary, size: 20),
          ]),
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.method, required this.selected, required this.onTap});
  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: method.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? scheme.primary.withValues(alpha: 0.08) : null,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(method.icon, color: scheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ExcludeSemantics(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(method.label, style: theme.textTheme.titleSmall),
                  Text(method.description,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? scheme.primary : scheme.outline),
          ]),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          Icon(icon, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: theme.textTheme.titleSmall),
              Text(subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            ]),
          ),
          ?trailing,
        ]),
      ),
    );
  }
}

/// Sticky bottom bar with the total and the main action.
class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({required this.total, required this.label, required this.onPressed, this.note});
  final double total;
  final String label;
  final String? note;
  final Future<void> Function() onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
        boxShadow: softShadow(context, strength: 1.4),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
          child: Row(children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total',
                    style: theme.textTheme.labelMedium?.copyWith(color: scheme.onSurfaceVariant)),
                Semantics(
                  liveRegion: true,
                  child: Text(rm(total),
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                ),
                if (note != null)
                  Text(note!,
                      style: theme.textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: LoadingButton(label: label, icon: Icons.lock_outline, onPressed: onPressed),
            ),
          ]),
        ),
      ),
    );
  }
}
