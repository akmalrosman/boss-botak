import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/shop_config.dart';
import '../../../core/format.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';
import '../../../state/cart_controller.dart';
import '../../../state/catalog_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/product_image.dart';

/// Screen 3 - Product details and add-to-cart.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.product, this.onGoToCart});

  final Product product;

  /// Opens the cart (used by "Buy now"). Hidden when null.
  final VoidCallback? onGoToCart;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    // Use the freshest copy from the catalogue (stock may have changed).
    final product =
        context.watch<CatalogController>().byId(widget.product.id) ?? widget.product;
    final inCart = context.select<CartController, int>((c) => c.quantityOf(product.id));
    final available = (product.stock - inCart).clamp(0, 99999);
    final qty = available == 0 ? 0 : _qty.clamp(1, available);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 720;

    final image = Hero(
      tag: 'product-${product.id}',
      child: ProductImage(imageUrl: product.imageUrl, semanticLabel: 'Photo of ${product.name}'),
    );

    Widget chip(IconData icon, String text, {Color? color}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: (color ?? scheme.primary).withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 16, color: color ?? scheme.primary),
            const SizedBox(width: 6),
            Text(text,
                style: theme.textTheme.labelLarge
                    ?.copyWith(color: color ?? scheme.primary, fontWeight: FontWeight.w700)),
          ]),
        );

    Widget tip(IconData icon, String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, size: 22, color: scheme.primary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: theme.textTheme.titleSmall),
                Text(body,
                    style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
              ]),
            ),
          ]),
        );

    final frozen = ShopConfig.frozenCategories.contains(product.category);

    final stockColor =
        product.isOutOfStock || product.isLowStock ? scheme.error : BrandColors.success;

    final details = Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(product.name, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 2),
                Text(product.unit,
                    style: theme.textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
              ]),
            ),
            const SizedBox(width: 12),
            Text(rm(product.price),
                style: theme.textTheme.headlineSmall?.copyWith(color: scheme.primary)),
          ]),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            chip(Icons.category_outlined, product.category),
            if (frozen) chip(Icons.ac_unit, 'Frozen'),
            Semantics(
              liveRegion: true,
              child: chip(
                product.isOutOfStock ? Icons.error_outline : Icons.inventory_2_outlined,
                product.isOutOfStock
                    ? 'Sold out'
                    : product.isLowStock
                        ? 'Only ${product.stock} left'
                        : 'In stock (${product.stock})',
                color: stockColor,
              ),
            ),
          ]),
          const SizedBox(height: 22),
          Text('About this product', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(product.description.isEmpty ? 'Homemade by Boss Botak.' : product.description,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.45)),
          const SizedBox(height: 22),
          Text(frozen ? 'Cooking & storage' : 'Storage', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          if (frozen) ...[
            tip(Icons.kitchen_outlined, 'Keep frozen at -18°C',
                'Best within 3 months. Do not refreeze after thawing.'),
            tip(Icons.outdoor_grill_outlined, 'Grill, steam or air-fry from frozen',
                'About 8-12 minutes until hot and fragrant.'),
          ] else
            tip(Icons.inventory_2_outlined, 'Keep in a cool, dry place',
                'Close the container tightly after opening to keep it fresh.'),
          if (inCart > 0)
            Text('You already have $inCart in your cart.',
                style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        ],
      ),
    );

    final bottomBar = Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
        boxShadow: softShadow(context, strength: 1.4),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(children: [
            QuantityStepper(
              value: qty,
              min: available == 0 ? 0 : 1,
              max: available,
              label: 'Quantity of ${product.name}',
              onChanged: (v) => setState(() => _qty = v),
            ),
            const SizedBox(width: 10),
            if (widget.onGoToCart != null && available > 0) ...[
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
                onPressed: () {
                  context.read<CartController>().add(product, qty);
                  showSnack(context, 'Added $qty x ${product.name} to cart');
                  setState(() => _qty = 1);
                },
                child: const Text('Add'),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: FilledButton(
                onPressed: available == 0
                    ? null
                    : () {
                        context.read<CartController>().add(product, qty);
                        final goToCart = widget.onGoToCart;
                        if (goToCart != null) {
                          // Buy now: straight to checkout in one tap.
                          Navigator.of(context).pop();
                          goToCart();
                        } else {
                          showSnack(context, 'Added $qty x ${product.name} to cart');
                          setState(() => _qty = 1);
                        }
                      },
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(available == 0
                      ? (product.isOutOfStock ? 'Sold out' : 'Max in cart')
                      : widget.onGoToCart != null
                          ? 'Buy now · ${rm(product.price * qty)}'
                          : 'Add to cart · ${rm(product.price * qty)}'),
                ),
              ),
            ),
          ]),
        ),
      ),
    );

    if (wide) {
      return Scaffold(
        appBar: AppBar(title: Text(product.name)),
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.sheet),
                  child: SizedBox.expand(child: image),
                ),
              ),
            ),
            Expanded(child: SingleChildScrollView(child: details)),
          ],
        ),
        bottomNavigationBar: bottomBar,
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            stretch: true,
            backgroundColor: scheme.surface,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: scheme.surfaceContainerLowest.withValues(alpha: 0.92),
                child: BackButton(color: scheme.onSurface),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(background: image),
            // Rounded "sheet" edge that the details slide up from.
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(24),
              child: Container(
                height: 24,
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(child: details),
        ],
      ),
      bottomNavigationBar: bottomBar,
    );
  }
}
