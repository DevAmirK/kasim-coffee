import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/cart_item.dart';

class OrderStore {
  static Future<void> resetProgress() async {
    await Supabase.instance.client.rpc('reset_progress');
  }

  static SupabaseQueryBuilder get _orders =>
      Supabase.instance.client.from('orders');
  static Future<List<OrderReceipt>> history({int limit = 1000}) async {
    final rows = await _orders
        .select()
        .order('sequence', ascending: false)
        .limit(limit);
    return rows.map(OrderReceipt.fromJson).toList();
  }

  static Future<List<OrderReceipt>> active(List<int> ids) async {
    final rows = await _orders
        .select()
        .inFilter('sequence', ids)
        .order('sequence', ascending: false);
    return rows.map(OrderReceipt.fromJson).toList();
  }

  static Future<OrderReceipt> save(List<CartItem> cart) async {
    final row = await _orders
        .insert({
          'items': [
            for (final item in cart)
              {
                'id': item.drink.id,
                'size': item.size,
                'milk': item.milk,
                'syrup': item.syrup,
              },
          ],
        })
        .select()
        .single();
    return OrderReceipt.fromJson(row);
  }
}

class OrderReceipt {
  OrderReceipt.fromJson(Map<String, dynamic> row)
    : sequence = (row['sequence'] ?? row['number']) as int,
      number = row['number'] as int,
      stamps = row['stamps'] as int,
      date = DateTime.parse(row['created_at'] as String)
          .toLocal()
          .toString()
          .substring(0, 16),
      total = (row['total'] as num).toDouble(),
      discount = (row['discount'] as num).toDouble(),
      prices = [
        for (final item in row['items'] as List)
          (item['price'] as num?)?.toDouble(),
      ],
      createdAt = DateTime.parse(row['created_at'] as String),
      items = [
        for (final item in row['items'] as List)
          [
            item['title'],
            item['size'],
            item['milk'],
            item['syrup'],
          ].where((v) => v != null && v != 'None' && v != '').join(' / '),
      ];
  final int sequence, number, stamps;
  final String date;
  final double total, discount;
  final DateTime createdAt;
  final List<double?> prices;
  final List<String> items;
}
