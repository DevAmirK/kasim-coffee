import 'dart:async';

import 'package:flutter/material.dart';

import '../data/order_store.dart';
import '../utils/format_price.dart';
import 'coffee_art.dart';

enum OrderStage {
  received('Order received', Icons.receipt_long_outlined, Color(0xFF375E91)),
  brewing('Preparing your order', Icons.local_cafe_outlined, Color(0xFF94510D)),
  ready('Ready for pickup', Icons.check_circle_outline, Color(0xFF14734B)),
  complete('Completed', Icons.task_alt, Color(0xFF465661));

  const OrderStage(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

class ActiveOrder extends ValueNotifier<OrderStage> {
  ActiveOrder(this.receipt, this.start, this.onReady)
    : super(OrderStage.received) {
    _advance();
  }
  final OrderReceipt receipt;
  final DateTime start;
  final VoidCallback onReady;
  Timer? _timer;
  void _advance() {
    final elapsed = DateTime.now()
        .difference(start)
        .inMilliseconds
        .clamp(0, 6000);
    value = OrderStage.values[elapsed ~/ 3000];
    if (value == OrderStage.ready) {
      if (_timer != null) onReady();
      return;
    }
    _timer = Timer(
      Duration(milliseconds: (value.index + 1) * 3000 - elapsed),
      _advance,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class OrderDetails extends StatelessWidget {
  const OrderDetails(this.order, {super.key, this.active});
  final OrderReceipt order;
  final ActiveOrder? active;
  @override
  Widget build(BuildContext context) {
    if (active == null) return receipt(context, OrderStage.complete);
    return ValueListenableBuilder(
      valueListenable: active!,
      builder: (context, stage, _) => receipt(context, stage),
    );
  }

  Widget receipt(BuildContext context, OrderStage stage) {
    return Scaffold(
      appBar: AppBar(title: Text('Order #${order.number}')),
      body: CoffeeBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              color: stage.color,
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Icon(stage.icon, size: 48, color: Colors.white),
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        stage.label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (active != null)
                      LinearProgressIndicator(
                        value: (stage.index + 1) / 3,
                        color: Colors.white,
                        backgroundColor: Colors.white30,
                      ),
                  ],
                ),
              ),
            ),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text(order.date),
                    subtitle: Text('Stamps: ${order.stamps}/10'),
                  ),
                  const Divider(height: 1),
                  for (int i = 0; i < order.items.length; i++)
                    ListTile(
                      title: Text(order.items[i]),
                      trailing: order.prices[i] == null
                          ? null
                          : Text('${formatPrice(order.prices[i]!)} ₸'),
                    ),
                  if (order.discount > 0)
                    ListTile(
                      title: const Text('Free drink reward'),
                      trailing: Text('−${formatPrice(order.discount)} ₸'),
                    ),
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('Total'),
                    trailing: Text(
                      '${formatPrice(order.total)} ₸',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(context, stage == OrderStage.ready),
              child: Text(
                stage == OrderStage.ready
                    ? 'I picked up my order'
                    : active == null
                    ? 'Done'
                    : 'Back to browsing',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
