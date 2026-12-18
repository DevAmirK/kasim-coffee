import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/drink.dart';
import 'drink_card.dart';

class DrinkGrid extends StatelessWidget {
  const DrinkGrid({
    super.key,
    required this.drinks,
    required this.onDrinkTap,
    this.animateImages = false,
  });
  final List<Drink> drinks;
  final ValueChanged<Drink> onDrinkTap;
  final bool animateImages;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final width = math.min(constraints.crossAxisExtent, 900.0);
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final columns = width < 300 * scale ? 1 : 2;
      final textScale = math.max(1.0, scale);
      final titleHeight = 2 * 16 * 1.15 * textScale;
      final buttonHeight = math.max(48.0, 20 + 24 * textScale);
      final cardWidth = (width - 12 * (columns - 1)) / columns;
      return SliverPadding(
        padding: EdgeInsets.symmetric(
          horizontal: (constraints.crossAxisExtent - width) / 2,
        ),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent:
                (cardWidth - 20) / 1.28 + 28 + titleHeight + buttonHeight,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => DrinkCard(
              drink: drinks[index],
              onTap: () => onDrinkTap(drinks[index]),
              animateImage: animateImages,
            ),
            childCount: drinks.length,
          ),
        ),
      );
    },
  );
}
