import 'package:flutter/material.dart';

import 'coffee_art.dart';
import '../theme/app_theme.dart';

class StampCard extends StatelessWidget {
  const StampCard({super.key, required this.stamps});
  final int stamps;
  @override
  Widget build(BuildContext context) {
    const ink = AppTheme.graphite;
    return Card(
      clipBehavior: Clip.antiAlias,
      color: AppTheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Coffee rewards',
                        style: TextStyle(
                          color: ink,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$stamps / 10 stamps',
                        style: const TextStyle(
                          color: ink,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        stamps >= 10
                            ? 'Free drink available!'
                            : 'Collect 10 stamps for a free drink.',
                        style: const TextStyle(color: ink),
                      ),
                    ],
                  ),
                ),
                const CustomPaint(size: Size.square(84), painter: CoffeeCup()),
              ],
            ),
            for (int row = 0; row < 2; row++)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(5, (col) {
                    final earned = row * 5 + col < stamps;
                    return Flexible(
                      child: Container(
                        width: 38,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: earned ? ink : Colors.white24,
                          border: Border.all(
                            color: earned ? ink : Colors.black45,
                          ),
                        ),
                        child: CustomPaint(
                          size: const Size.square(23),
                          painter: BeanStamp(
                            earned ? AppTheme.primary : Colors.black45,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
