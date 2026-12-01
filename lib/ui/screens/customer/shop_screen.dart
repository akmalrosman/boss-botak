import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/shop_config.dart';
import '../../../core/format.dart';
import '../../../core/pricing.dart';
import '../../../core/theme.dart';
import '../../../models/product.dart';
import '../../../services/contact_service.dart';
import '../../../state/cart_controller.dart';
import '../../../state/catalog_controller.dart';
import '../../../state/session_controller.dart';
import '../../widgets/adaptive_nav.dart';
import '../../widgets/common.dart';
import '../../widgets/product_image.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';

/// Screen 2 - Shop home: address header, search, promotions, categories
/// and the product menu.
///
/// [saleMode] is used by the owner to record a WhatsApp / walk-in sale.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, this.saleMode = false});

  final bool saleMode;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Product> _filter(List<Product> all) {
    final q = _query.trim().toLowerCase();
    return all.where((p) {
      if (_category != null && p.category != _category) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.category.toLowerCase().contains(q) ||
          p.description.toLowerCase().contains(q);
    }).toList();
  }

  void _openCart() {
    if (widget.saleMode) {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const CartScreen(saleMode: true)));
    } else {
      context.read<ShellNavigator>().go(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogController>();
    final products = _filter(catalog.activeProducts);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final cart = context.watch<CartController>();

    final content = RefreshIndicator(
      onRefresh: catalog.refresh,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: widget.saleMode
                ? const _SaleHeader()
                : _HomeHeader(search: _search, onSearch: (v) => setState(() => _query = v)),
          ),
          if (widget.saleMode)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: _SearchField(
                    controller: _search, onChanged: (v) => setState(() => _query = v)),
              ),
            ),
          SliverToBoxAdapter(
            child: OfflineBanner(visible: catalog.offline, onRetry: catalog.refresh),
          ),
          if (!widget.saleMode && _query.isEmpty)
            const SliverToBoxAdapter(child: _PromoCarousel()),
          SliverToBoxAdapter(
            child: _CategoryRow(
              products: catalog.activeProducts,
              selected: _category,
              onSelected: (c) => setState(() => _category = c),
            ),
          ),
          SliverToBoxAdapter(
            child: SectionHeader(
              _query.isNotEmpty ? 'Results' : (_category ?? 'Our menu'),
              subtitle: '${products.length} item${products.length == 1 ? '' : 's'} · frozen, ready to cook',
            ),
          ),
          if (catalog.loading && catalog.products.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (catalog.error != null && catalog.products.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.wifi_off,
                title: 'Could not load products',
                message: catalog.error,
                action: FilledButton(onPressed: catalog.refresh, child: const Text('Try again')),
              ),
            )
          else if (products.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: Icons.search_off,
                title: 'No products found',
                message: 'Try another keyword or category.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 240,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  // Grows with the user's font size so text never overflows.
                  mainAxisExtent: 142 + 118 * textScale.clamp(1.0, 2.2),
                ),
                itemCount: products.length,
                itemBuilder: (context, i) => _ProductCard(product: products[i], onGoToCart: _openCart),
              ),
            ),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(bottom: false, child: content),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: cart.isEmpty
          ? null
          : _CartBar(
              count: cart.count,
              total: cart.subtotal,
              label: widget.saleMode ? 'Checkout' : 'View cart',
              onTap: _openCart,
            ),
    );
  }
}

// ---------------------------------------------------------------- header
class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.search, required this.onSearch});
  final TextEditingController search;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final user = context.watch<SessionController>().user;
    final firstName = (user?.fullName ?? '').split(' ').first;
    final address = user?.address ?? '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.read<ShellNavigator>().go(3),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Icon(Icons.location_on, color: scheme.primary, size: 22),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Deliver to',
                              style: theme.textTheme.labelSmall
                                  ?.copyWith(color: scheme.onSurfaceVariant)),
                          Row(children: [
                            Flexible(
                              child: Text(
                                address.isEmpty ? 'Set your address' : address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            const Icon(Icons.keyboard_arrow_down, size: 20),
                          ]),
                        ],
                      ),
                    ),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _RoundIconButton(
              icon: Icons.chat_outlined,
              tooltip: 'Chat with Boss Botak on WhatsApp',
              onPressed: () => runWithFeedback(
                context,
                () => context
                    .read<ContactService>()
                    .whatsappShop(message: 'Hi Boss Botak, saya nak tanya pasal tempahan.'),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Text(firstName.isEmpty ? 'Hi there!' : 'Hi, $firstName!',
              style: theme.textTheme.titleMedium?.copyWith(color: scheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          Text('What would you like\nto order today?', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _SearchField(controller: search, onChanged: onSearch),
          ),
        ],
      ),
    );
  }
}

class _SaleHeader extends StatelessWidget {
  const _SaleHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 12),
      child: Row(children: [
        const BackButton(),
        Expanded(child: Text('New sale - pick products', style: theme.textTheme.titleLarge)),
      ]),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: softShadow(context, strength: 0.7),
      ),
      child: TextField(
        controller: widget.controller,
        onChanged: (v) {
          setState(() {});
          widget.onChanged(v);
        },
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search otak-otak, pepes...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: widget.controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    widget.controller.clear();
                    setState(() {});
                    widget.onChanged('');
                  },
                ),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide(color: scheme.primary, width: 1.6),
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.tooltip, required this.onPressed});
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        shape: BoxShape.circle,
        boxShadow: softShadow(context, strength: 0.7),
      ),
      child: IconButton(tooltip: tooltip, icon: Icon(icon), onPressed: onPressed),
    );
  }
}

// ---------------------------------------------------------------- promos
class _Promo {
  const _Promo(this.tag, this.title, this.body, this.bg, this.fg, this.tagBg, this.image);
  final String tag;
  final String title;
  final String body;
  final Color bg;
  final Color fg;
  final Color tagBg;
  final String image;
}

class _PromoCarousel extends StatefulWidget {
  const _PromoCarousel();

  @override
  State<_PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<_PromoCarousel> {
  final _controller = PageController(viewportFraction: 0.9);
  int _page = 0;
  Timer? _timer;

  static final _promos = [
    const _Promo('OPEN TEMPAHAN', 'Khas untuk open house!',
        'Pre-order early for your majlis and family gatherings.', BrandColors.sunYellow,
        BrandColors.onSunYellow, BrandColors.chilli, 'pepes'),
    _Promo(
        'FREE DELIVERY',
        'Free delivery from ${rm(PricingPolicy.freeDeliveryThreshold)}',
        'Delivered to your door within ${PricingPolicy.maxDeliveryKm.round()} km.',
        BrandColors.leafGreen,
        Colors.white,
        BrandColors.chilli,
        'otak_otak'),
    _Promo(
        'SAVE ${(PricingPolicy.bulkDiscountRate * 100).round()}%',
        'Big order? Save more',
        '${(PricingPolicy.bulkDiscountRate * 100).round()}% off orders above '
            '${rm(PricingPolicy.bulkDiscountThreshold)}.',
        BrandColors.chilli,
        Colors.white,
        BrandColors.leafGreen,
        'combo'),
  ];

  @override
  void initState() {
    super.initState();
    // Gentle auto-scroll; stops when animations are turned off for accessibility.
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_controller.hasClients) return;
      if (MediaQuery.of(context).disableAnimations) return;
      final next = (_page + 1) % _promos.length;
      _controller.animateToPage(next,
          duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final height = 150 * (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1.0, 1.6);
    return Column(children: [
      const SizedBox(height: 16),
      SizedBox(
        height: height,
        child: PageView.builder(
          controller: _controller,
          itemCount: _promos.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: _PromoCard(promo: _promos[i]),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Semantics(
        label: 'Promotion ${_page + 1} of ${_promos.length}',
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _promos.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _page ? scheme.primary : scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
          ],
        ),
      ),
    ]);
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({required this.promo});
  final _Promo promo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      label: 'Promotion: ${promo.title}. ${promo.body}',
      child: ExcludeSemantics(
        child: Container(
          decoration: BoxDecoration(
            color: promo.bg,
            borderRadius: BorderRadius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(children: [
            Expanded(
              flex: 6,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: promo.tagBg, borderRadius: BorderRadius.circular(8)),
                      child: Text(promo.tag,
                          style: const TextStyle(
                              color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11)),
                    ),
                    const SizedBox(height: 8),
                    Text(promo.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge
                            ?.copyWith(color: promo.fg, fontWeight: FontWeight.w900, height: 1.1)),
                    const SizedBox(height: 4),
                    Text(promo.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: promo.fg)),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: SizedBox.expand(
                child: ClipPath(
                  clipper: _ArcClipper(),
                  child: Image.asset(ProductImage.assetPath(promo.image), fit: BoxFit.cover),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Curved left edge for the promo photo.
class _ArcClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width * 0.22, 0)
    ..lineTo(s.width, 0)
    ..lineTo(s.width, s.height)
    ..lineTo(s.width * 0.22, s.height)
    ..quadraticBezierTo(-s.width * 0.12, s.height / 2, s.width * 0.22, 0)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// ------------------------------------------------------------ categories
class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.products, required this.selected, required this.onSelected});
  final List<Product> products;
  final String? selected;
  final ValueChanged<String?> onSelected;

  String _imageFor(String? category) {
    if (category == null) return 'combo';
    final match = products.where((p) => p.category == category && p.imageUrl.startsWith('asset:'));
    return match.isEmpty ? 'combo' : match.first.imageUrl.substring(6);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final items = <String?>[null, ...ShopConfig.productCategories];
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final c in items)
              Semantics(
                button: true,
                selected: selected == c,
                label: 'Category ${c ?? 'All'}',
                child: ExcludeSemantics(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onSelected(c),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Column(children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected == c ? scheme.primary : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                          child: ClipOval(
                            child: SizedBox.square(
                              dimension: 60,
                              child: c == null
                                  ? Container(
                                      color: scheme.primaryContainer,
                                      child: Icon(Icons.restaurant_menu,
                                          color: scheme.onPrimaryContainer, size: 28),
                                    )
                                  : Image.asset(ProductImage.assetPath(_imageFor(c)),
                                      fit: BoxFit.cover),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          c ?? 'All',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: selected == c ? FontWeight.w800 : FontWeight.w500,
                            color: selected == c ? scheme.primary : scheme.onSurface,
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------------------- product
class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onGoToCart});
  final Product product;
  final VoidCallback onGoToCart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cart = context.read<CartController>();
    final qty = context.select<CartController, int>((c) => c.quantityOf(product.id));

    void open() => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ProductDetailScreen(product: product, onGoToCart: onGoToCart),
        ));

    void add() {
      final added = cart.add(product);
      if (added == 0) {
        showSnack(context, 'No more stock available for ${product.name}', error: true);
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(Radii.card),
        boxShadow: softShadow(context),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.card),
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 126,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(fit: StackFit.expand, children: [
                      Hero(
                        tag: 'product-${product.id}',
                        child: ProductImage(
                            imageUrl: product.imageUrl,
                            semanticLabel: 'Photo of ${product.name}'),
                      ),
                      if (product.isOutOfStock || product.isLowStock)
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: product.isOutOfStock ? scheme.error : BrandColors.chilli,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              product.isOutOfStock ? 'Sold out' : 'Only ${product.stock} left',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                    ]),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 10, 2, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(product.name,
                            style: theme.textTheme.titleSmall,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(product.unit,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: scheme.onSurfaceVariant),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const Spacer(),
                        Row(children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(rm(product.price),
                                  maxLines: 1,
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w900)),
                            ),
                          ),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (child, a) =>
                                ScaleTransition(scale: a, child: child),
                            child: qty == 0
                                ? IconButton.filled(
                                    key: const ValueKey('add'),
                                    tooltip: 'Add ${product.name} to cart',
                                    onPressed: product.isOutOfStock ? null : add,
                                    icon: const Icon(Icons.add),
                                  )
                                : QuantityStepper(
                                    key: const ValueKey('stepper'),
                                    value: qty,
                                    max: product.stock,
                                    dense: true,
                                    accent: true,
                                    label: 'Quantity of ${product.name}',
                                    onChanged: (v) => cart.setQuantity(product, v),
                                  ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------------------- cart bar
class _CartBar extends StatelessWidget {
  const _CartBar({
    required this.count,
    required this.total,
    required this.label,
    required this.onTap,
  });

  final int count;
  final double total;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: (width - 32).clamp(0, 560)),
      child: Semantics(
        button: true,
        label: '$label, $count ${count == 1 ? 'item' : 'items'}, ${rm(total)}',
        child: ExcludeSemantics(
          child: Material(
            color: scheme.primary,
            shape: const StadiumBorder(),
            elevation: 6,
            shadowColor: Colors.black38,
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: scheme.onPrimary.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('$count ${count == 1 ? 'item' : 'items'}',
                        style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(rm(total),
                        style: TextStyle(
                            color: scheme.onPrimary, fontWeight: FontWeight.w900, fontSize: 16)),
                  ),
                  Text(label,
                      style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 6),
                  Icon(Icons.arrow_forward, color: scheme.onPrimary, size: 20),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
