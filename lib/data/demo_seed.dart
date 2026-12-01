import 'dart:math';

import '../config/shop_config.dart';
import '../core/pricing.dart';
import '../models/expense.dart';
import '../models/order.dart';
import '../models/product.dart';

/// Sample data for Demo mode. Prices are placeholders - edit them in the app
/// (Inventory screen) or here to match Boss Botak's real price list.
class DemoSeed {
  DemoSeed._();

  static const adminEmail = 'boss@bossbotak.demo';
  static const adminPassword = 'BossBotak123';
  static const customerEmail = 'aisyah@demo.my';
  static const customerPassword = 'Demo1234';

  static List<Product> products(DateTime now) => [
        // Costs are placeholders (about 60% of price) until confirmed.
        // Items with price 0 are hidden until Boss Botak sets a price.
        Product(
          id: 'p_otak',
          name: 'Otak-Otak Ikan Original',
          category: 'Otak-Otak',
          unit: '10 pcs / pack',
          price: 12,
          cost: 6.5,
          stock: 80,
          lowStockThreshold: 15,
          imageUrl: 'asset:otak_otak',
          description: 'Lembut! Berperisa! Spicy fish paste wrapped in leaf strips, Johor style. Frozen - grill, pan-fry or air-fry for 8-10 minutes.',
          isActive: true,
          createdAt: now,
        ),
        Product(
          id: 'p_pepes_ayam',
          name: 'Pepes Ayam',
          category: 'Pepes',
          unit: '1 pc',
          price: 0.5,
          cost: 0.3,
          stock: 40,
          lowStockThreshold: 50,
          imageUrl: 'asset:pepes',
          description: 'Spiced chicken grilled in banana leaf parcels - a family favourite.',
          isActive: true,
          createdAt: now,
        ),
        Product(
          id: 'p_combo',
          name: 'Combo Set',
          category: 'Combo',
          unit: '20 otak-otak + 10 pepes',
          price: 50,
          cost: 28,
          stock: 15,
          lowStockThreshold: 5,
          imageUrl: 'asset:combo',
          description: 'Khas untuk open house! The best of both - sesuai untuk tetamu & keluarga tersayang.',
          isActive: true,
          createdAt: now,
        ),
        Product(
          id: 'p_pisang_salai',
          name: 'Pisang Salai',
          category: 'Snacks',
          unit: '1 container',
          price: 10,
          cost: 6,
          stock: 30,
          lowStockThreshold: 8,
          imageUrl: 'asset:pisang_salai',
          description: 'Smoked banana - chewy and naturally sweet. Packed in a sealed container.',
          isActive: true,
          createdAt: now,
        ),
        Product(
          id: 'p_bahulu_gulung',
          name: 'Bahulu Gulung Sedap',
          category: 'Cakes',
          unit: '1 roll',
          price: 6,
          cost: 3.6,
          stock: 20,
          lowStockThreshold: 5,
          imageUrl: 'asset:bahulu_gulung',
          description: 'Soft, fluffy bahulu roll with a sweet filling.',
          isActive: true,
          createdAt: now,
        ),
        Product(
          id: 'p_rainbow_cookies',
          name: 'Rainbow Cookies',
          category: 'Cookies',
          unit: '± 60 pcs / jar',
          price: 29,
          cost: 17.4,
          stock: 15,
          lowStockThreshold: 5,
          imageUrl: 'asset:rainbow_cookies',
          description: 'Colourful crunchy cookies, about 60 pieces per jar.',
          isActive: true,
          createdAt: now,
        ),
        Product(
          id: 'p_belinja_flakes',
          name: 'Belinja Flakes',
          category: 'Cookies',
          unit: '± 40 pcs / jar',
          price: 30,
          cost: 18,
          stock: 15,
          lowStockThreshold: 5,
          imageUrl: 'asset:belinja_flakes',
          description: 'Crunchy flakes with dried fruit, about 40 pieces per jar.',
          isActive: true,
          createdAt: now,
        ),
        Product(
          id: 'p_tart_sepit',
          name: 'Tart Sepit',
          category: 'Cookies',
          unit: '± 40 pcs / jar',
          price: 29,
          cost: 17.4,
          stock: 15,
          lowStockThreshold: 5,
          imageUrl: 'asset:tart_sepit',
          description: 'Classic pineapple tart, about 40 pieces per jar.',
          isActive: true,
          createdAt: now,
        ),
        Product(
          id: 'p_almond_double_choc',
          name: 'Almond Double Choc',
          category: 'Cookies',
          unit: '± 40 pcs / jar',
          price: 30,
          cost: 18,
          stock: 15,
          lowStockThreshold: 5,
          imageUrl: 'asset:almond_double_choc',
          description: 'Double chocolate cookies with almond, about 40 pieces per jar.',
          isActive: true,
          createdAt: now,
        ),
        Product(
          id: 'p_pineapple_cheese_bar',
          name: 'Pineapple Cheese Bar',
          category: 'Cookies',
          unit: '± 40 pcs / jar',
          price: 30,
          cost: 18,
          stock: 15,
          lowStockThreshold: 5,
          imageUrl: 'asset:pineapple_cheese_bar',
          description: 'Pineapple and cheese bars, about 40 pieces per jar.',
          isActive: true,
          createdAt: now,
        ),
        Product(
          id: 'p_popia_cheese',
          name: 'Popia Cheese',
          category: 'Snacks',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:popia_cheese',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
        Product(
          id: 'p_popia_kacang',
          name: 'Popia Kacang Tumbuk',
          category: 'Snacks',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:popia_kacang',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
        Product(
          id: 'p_kek_kukus',
          name: 'Kek Kukus Buah',
          category: 'Cakes',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:kek_kukus',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
        Product(
          id: 'p_stick_oreo',
          name: 'Stick Oreo',
          category: 'Cookies',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:stick_oreo',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
        Product(
          id: 'p_stick_nestum',
          name: 'Stick Nestum',
          category: 'Cookies',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:stick_nestum',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
        Product(
          id: 'p_stick_almond',
          name: 'Stick Almond',
          category: 'Cookies',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:stick_almond',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
        Product(
          id: 'p_stick_strawberry',
          name: 'Stick Strawberry',
          category: 'Cookies',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:stick_strawberry',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
        Product(
          id: 'p_rempeyek',
          name: 'Rempeyek Mini Mix',
          category: 'Snacks',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:rempeyek',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
        Product(
          id: 'p_bangkit',
          name: 'Bangkit Santan',
          category: 'Cookies',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:bangkit',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
        Product(
          id: 'p_kerepek_pisang',
          name: 'Kerepek Pisang Tanduk',
          category: 'Snacks',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:kerepek_pisang',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
        Product(
          id: 'p_almond_beryls',
          name: 'Almond Beryls Crunchy',
          category: 'Cookies',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:almond_beryls',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
        Product(
          id: 'p_kerepek_gunting',
          name: 'Kerepek Gunting Berempah',
          category: 'Snacks',
          unit: '1 pack',
          price: 0,
          cost: 0,
          stock: 0,
          lowStockThreshold: 5,
          imageUrl: 'asset:kerepek_gunting',
          description: 'Price to be confirmed by Boss Botak.',
          isActive: false,
          createdAt: now,
        ),
      ];

  static const _customers = [
    ('Aisyah Rahman', '012-3456789'),
    ('Kak Ros', '013-2233445'),
    ('Encik Hafiz', '019-7788990'),
    ('Mei Ling', '016-5566778'),
    ('Puan Salmah', '011-23456789'),
    ('Rizal Catering', '017-8899001'),
    ('Nurul Huda', '014-6677889'),
  ];

  static List<Order> orders(
    List<Product> products,
    DateTime now, {
    required String demoCustomerId,
  }) {
    final rnd = Random(42);
    final list = <Order>[];
    var no = 1001;
    for (var daysAgo = 75; daysAgo >= 0; daysAgo--) {
      // Busier towards festive season / weekends.
      final day = now.subtract(Duration(days: daysAgo));
      final weekend = day.weekday >= DateTime.friday;
      final count = rnd.nextInt(weekend ? 3 : 2);
      for (var k = 0; k < count; k++) {
        final c = _customers[rnd.nextInt(_customers.length)];
        final lines = <OrderItem>[];
        final picks = (products.where((p) => p.isActive && p.price > 0).toList()..shuffle(rnd))
            .take(1 + rnd.nextInt(3));
        for (final p in picks) {
          lines.add(OrderItem(
            productId: p.id,
            productName: p.name,
            unitPrice: p.price,
            unitCost: p.cost,
            // Cheap single pieces are bought in tens; packs in small numbers.
            quantity: p.price < 1
                ? 10 * (1 + rnd.nextInt(5))
                : 1 + rnd.nextInt(p.price > 40 ? 2 : 5),
          ));
        }
        final subtotal = lines.fold(0.0, (s, i) => s + i.lineTotal);
        final delivery = rnd.nextBool();
        final km = 2 + rnd.nextDouble() * 12;
        final totals = PricingPolicy.totals(
            subtotal: subtotal, delivery: delivery, distanceKm: km);
        final created = DateTime(day.year, day.month, day.day,
            9 + rnd.nextInt(12), rnd.nextInt(60));
        if (created.isAfter(now)) continue;
        final isAisyah = c.$1 == 'Aisyah Rahman';
        final status = daysAgo > 3
            ? (rnd.nextInt(14) == 0 ? OrderStatus.cancelled : OrderStatus.completed)
            : OrderStatus.flow[rnd.nextInt(4)];
        final source = isAisyah
            ? OrderSource.app
            : (rnd.nextInt(3) == 0 ? OrderSource.walkIn : OrderSource.whatsapp);
        list.add(Order(
          id: 'o_$no',
          orderNo: no++,
          customerId: isAisyah ? demoCustomerId : null,
          customerName: c.$1,
          customerPhone: c.$2,
          items: lines,
          subtotal: totals.subtotal,
          deliveryFee: totals.deliveryFee,
          discount: totals.discount,
          total: totals.total,
          fulfilment: delivery ? Fulfilment.delivery : Fulfilment.pickup,
          address: delivery ? 'Taman Bukit Pasir, ${ShopConfig.shopAddress}' : '',
          lat: delivery ? ShopConfig.shopLat + 0.02 : null,
          lng: delivery ? ShopConfig.shopLng + 0.03 : null,
          distanceKm: delivery ? double.parse(km.toStringAsFixed(1)) : null,
          scheduledFor: created.add(Duration(days: 1 + rnd.nextInt(3))),
          paymentMethod:
              rnd.nextBool() ? PaymentMethod.duitnow : PaymentMethod.fpx,
          paymentStatus: status == OrderStatus.completed || rnd.nextBool()
              ? PaymentStatus.paid
              : PaymentStatus.unpaid,
          status: status,
          source: source,
          createdAt: created,
        ));
      }
    }
    return list.reversed.toList();
  }

  static List<Expense> expenses(DateTime now) {
    final items = <(int, String, String, double)>[
      (2, 'Fish paste (ikan tenggiri) 10kg', 'Ingredients', 220),
      (4, 'Banana leaves & lidi', 'Packaging', 35),
      (6, 'Petrol - deliveries', 'Transport', 60),
      (9, 'Vacuum seal bags', 'Packaging', 48),
      (12, 'Facebook ads - Raya promo', 'Marketing', 50),
      (15, 'Spices & coconut milk', 'Ingredients', 95),
      (20, 'Electricity (freezer)', 'Utilities', 120),
      (26, 'Fish paste (ikan tenggiri) 10kg', 'Ingredients', 220),
      (31, 'Chicken 8kg', 'Ingredients', 92),
      (38, 'Petrol - deliveries', 'Transport', 55),
      (45, 'Chest freezer deposit', 'Equipment', 300),
      (52, 'Fish paste (ikan tenggiri) 10kg', 'Ingredients', 215),
      (60, 'Electricity (freezer)', 'Utilities', 110),
      (68, 'Printing stickers & flyers', 'Marketing', 40),
    ];
    return [
      for (final (i, e) in items.indexed)
        Expense(
          id: 'e_$i',
          title: e.$2,
          category: e.$3,
          amount: e.$4,
          spentOn: now.subtract(Duration(days: e.$1)),
        ),
    ];
  }
}
