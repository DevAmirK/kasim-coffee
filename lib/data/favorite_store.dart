import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/product.dart';

class FavoriteStore {
  static SupabaseQueryBuilder get _favorites =>
      Supabase.instance.client.from('favorites');

  static Future<List<Product>> load(String userId) async {
    final rows = await _favorites
        .select('products!inner(data)')
        .eq('user_id', userId)
        .order('created_at')
        .order('drink_id');
    return [
      for (final row in rows)
        Product.fromJson(row['products']['data'] as Map<String, dynamic>),
    ];
  }

  static Future<void> setFavorite(
    String userId,
    String drinkId,
    bool liked,
  ) async {
    if (liked) {
      await _favorites.upsert({
        'user_id': userId,
        'drink_id': drinkId,
      }, ignoreDuplicates: true);
    } else {
      await _favorites.delete().eq('user_id', userId).eq('drink_id', drinkId);
    }
  }
}
