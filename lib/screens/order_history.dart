import 'package:flutter/material.dart';

import '../data/order_store.dart';
import '../utils/format_price.dart';
import '../widgets/coffee_art.dart';
import '../widgets/order_details.dart';

class OrderHistory extends StatefulWidget {
  const OrderHistory({
    super.key,
    required this.activeOrders,
    required this.onOpen,
  });
  final ValueNotifier<List<ActiveOrder>> activeOrders;
  final ValueChanged<OrderReceipt> onOpen;
  @override
  State<OrderHistory> createState() => _OrderHistoryState();
}

class _OrderHistoryState extends State<OrderHistory> {
  late Future<List<OrderReceipt>> orders = OrderStore.history();

  String dayLabel(BuildContext context, DateTime time) {
    final day = DateUtils.dateOnly(time.toLocal());
    final today = DateUtils.dateOnly(DateTime.now());
    if (day == today) return 'Today';
    if (day == DateTime(today.year, today.month, today.day - 1)) {
      return 'Yesterday';
    }
    return MaterialLocalizations.of(context).formatMediumDate(day);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Order history')),
    body: CoffeeBackground(
      child: SizedBox.expand(
        child: FutureBuilder(
          future: orders,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: FilledButton(
                  onPressed: () =>
                      setState(() => orders = OrderStore.history()),
                  child: const Text('Retry'),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final receipts = snapshot.data!
                .where((order) => order.items.isNotEmpty)
                .toList();
            if (receipts.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.receipt_long_outlined, size: 54),
                    SizedBox(height: 12),
                    Text('No orders yet'),
                  ],
                ),
              );
            }
            return ValueListenableBuilder(
              valueListenable: widget.activeOrders,
              builder: (context, active, _) {
                final current = {
                  for (final item in active) item.receipt.sequence: item,
                };
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  itemCount: receipts.length,
                  itemBuilder: (context, index) {
                    final order = receipts[index];
                    final tracking = current[order.sequence];
                    final newDay =
                        index == 0 ||
                        !DateUtils.isSameDay(
                          order.createdAt.toLocal(),
                          receipts[index - 1].createdAt.toLocal(),
                        );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (newDay)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(6, 16, 6, 6),
                            child: Text(
                              dayLabel(context, order.createdAt),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        if (tracking == null)
                          ticket(order, OrderStage.complete)
                        else
                          ValueListenableBuilder(
                            valueListenable: tracking,
                            builder: (context, status, _) =>
                                ticket(order, status),
                          ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    ),
  );
  Widget ticket(OrderReceipt order, OrderStage stage) {
    final counts = <String, int>{};
    for (final item in order.items) {
      final name = item.split(' / ').first;
      counts[name] = (counts[name] ?? 0) + 1;
    }
    final summary = counts.entries
        .map(
          (entry) =>
              entry.value > 1 ? '${entry.value} × ${entry.key}' : entry.key,
        )
        .join(', ');
    final theme = Theme.of(context);
    final time = TimeOfDay.fromDateTime(order.createdAt.toLocal())
        .format(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => widget.onOpen(order),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Order #${order.number}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${formatPrice(order.total)} ₸',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 20),
                ],
              ),
              const SizedBox(height: 6),
              Text(summary, maxLines: 2, overflow: TextOverflow.ellipsis),
              const Divider(height: 24),
              Row(
                children: [
                  Icon(
                    stage.icon,
                    size: 18,
                    color: stage == OrderStage.complete
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.brightness == Brightness.dark
                        ? Color.lerp(stage.color, Colors.white, 0.55)
                        : stage.color,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(stage.label, style: theme.textTheme.labelLarge),
                  ),
                  Text(time, style: theme.textTheme.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
