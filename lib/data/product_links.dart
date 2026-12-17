import 'package:flutter/foundation.dart';

// Keep the last requested product until authentication and catalog loading finish.
class ProductLinks extends ValueNotifier<String?> {
  ProductLinks() : super(null);
  static final pending = ProductLinks();
  void receive(Uri uri) {
    final parts = uri.pathSegments;
    if (uri.scheme == 'narxoz' &&
        uri.host == 'store' &&
        !uri.hasPort &&
        uri.userInfo.isEmpty &&
        parts.length == 2 &&
        parts.first == 'product' &&
        RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(parts.last)) {
      value = parts.last;
    }
  }
}
