import '../utils/format_price.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/product.dart';
import '../widgets/category_badge.dart';
import '../widgets/sticky_action_bar.dart';

import '../models/drink.dart';
import '../models/cart_item.dart';

import '../widgets/drink_image.dart';

class DrinkDetailScreen extends StatefulWidget {
  const DrinkDetailScreen({
    super.key,
    required this.drink,
    this.initialItem,
    this.points,
    this.votes,
    this.saveVote,
    required this.liked,
    required this.rating,
    required this.rated,
    required this.onFavorite,
    required this.onRatingChanged,
    required this.onRatingCleared,
    required this.onAddToCart,
  });
  final int? points, votes;
  final Future<bool> Function(double?)? saveVote;
  final CartItem? initialItem;
  final Drink drink;
  final bool liked;
  final double rating;
  final bool rated;
  final Future<bool?> Function()? onFavorite;
  final ValueChanged<double> onRatingChanged;
  final VoidCallback onRatingCleared;
  final ValueChanged<CartItem> onAddToCart;
  @override
  State<DrinkDetailScreen> createState() => _DrinkDetailScreenState();
}

class _DrinkDetailScreenState extends State<DrinkDetailScreen> {
  late String size = widget.initialItem?.size ?? widget.drink.defaultSize;
  late String milk = widget.initialItem?.milk ?? widget.drink.defaultMilk;
  late String syrup = widget.initialItem?.syrup ?? 'None';
  late double currentRating = widget.rating;
  late bool hasRated = widget.rated;
  late bool isLiked = widget.liked;
  bool savingFavorite = false;

  Future<void> toggleFavorite() async {
    setState(() => savingFavorite = true);
    try {
      final liked = await widget.onFavorite!();
      if (mounted && liked != null) setState(() => isLiked = liked);
    } finally {
      if (mounted) setState(() => savingFavorite = false);
    }
  }

  CartItem get selectedItem =>
      CartItem(drink: widget.drink, size: size, milk: milk, syrup: syrup);
  double get price => selectedItem.price;

  int page = 0;
  List<String> get photos {
    final drink = widget.drink;
    return drink is Product && drink.gallery.isNotEmpty
        ? drink.gallery
        : [drink.imageUrl];
  }

  void share() {
    final link =
        'narxoz://store/product/${Uri.encodeComponent(widget.drink.id)}';
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ListTile(
            title: SelectableText(link),
            trailing: TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: link));
                if (sheet.mounted) Navigator.pop(sheet);
              },
              child: const Text('Copy'),
            ),
          ),
        ),
      ),
    );
  }

  Widget options(
    String label,
    List<String> values,
    String selected,
    ValueChanged<String> change,
  ) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 5),
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final segmentWidth = (constraints.maxWidth - 8) / values.length;
            return Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeInOutCubic,
                    left: segmentWidth * values.indexOf(selected),
                    top: 0,
                    bottom: 0,
                    width: segmentWidth,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                  Row(
                    children: values
                        .map(
                          (value) => Expanded(
                            child: Semantics(
                              selected: value == selected,
                              button: true,
                              child: InkWell(
                                splashFactory: NoSplash.splashFactory,
                                overlayColor: const WidgetStatePropertyAll(
                                  Colors.transparent,
                                ),
                                borderRadius: BorderRadius.circular(24),
                                onTap: () {
                                  if (value != selected) change(value);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 5,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      label == 'Size'
                                          ? '$value (${widget.drink.volumeFor(value)} ml)'
                                          : value,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    ),
  );

  bool voting = false;
  String get scoreLabel {
    if (widget.votes == null) return widget.drink.rating.toStringAsFixed(1);
    final count = widget.votes! + (hasRated ? 1 : 0);
    final average = (widget.points! + (hasRated ? currentRating : 0)) / count;
    return '${average.toStringAsFixed(1)} ($count)';
  }

  Future<void> submitVote(BuildContext sheet, double? value) async {
    if (voting) return;
    voting = true;
    Navigator.pop(sheet);
    final saved = await widget.saveVote?.call(value) ?? true;
    voting = false;
    if (!mounted || !saved) return;
    setState(() {
      hasRated = value != null;
      if (value != null) currentRating = value;
    });
    if (value == null) {
      widget.onRatingCleared();
    } else {
      widget.onRatingChanged(value);
    }
  }

  void showRating() => showModalBottomSheet<void>(
    context: context,
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Rate this drink',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (index) => IconButton(
                  tooltip: 'Rate ${index + 1} stars',
                  icon: Icon(
                    index < currentRating && hasRated
                        ? Icons.star
                        : Icons.star_border,
                  ),
                  onPressed: () => submitVote(context, index + 1.0),
                ),
              ),
            ),
            if (hasRated)
              TextButton(
                onPressed: () => submitVote(context, null),
                child: const Text('Remove rating'),
              ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    bottomNavigationBar: StickyActionBar(
      price: price,
      label: widget.initialItem == null ? 'Add to Cart' : 'Save changes',
      onPressed: () => widget.onAddToCart(selectedItem),
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'product_image_${widget.drink.id}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: PageView.builder(
                        itemCount: photos.length,
                        onPageChanged: (index) => setState(() => page = index),
                        itemBuilder: (_, index) => DrinkImage(
                          drink: widget.drink,
                          imageUrl: photos[index],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Chip(label: Text('${page + 1} / ${photos.length}')),
                  ),
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: IconButton.filledTonal(
                      tooltip: 'Share',
                      onPressed: share,
                      icon: const Icon(Icons.share_outlined),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: IconButton.filledTonal(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                  if (widget.initialItem == null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: IconButton.filledTonal(
                        tooltip: 'Favorite',
                        onPressed: savingFavorite || widget.onFavorite == null
                            ? null
                            : toggleFavorite,
                        icon: Icon(
                          isLiked ? Icons.favorite : Icons.favorite_border,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                photos.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.all(4),
                  width: index == page ? 16 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: index == page
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            Center(child: CategoryBadge(label: widget.drink.category)),
            const SizedBox(height: 10),
            Text(
              widget.drink.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
            ),
            Center(
              child: InkWell(
                onTap: widget.initialItem == null ? showRating : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.star,
                        size: 18,
                        color: Color(0xFF9A6800),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$scoreLabel  ·  ${hasRated ? 'Your rating: ${currentRating.round()}' : 'Rate drink'}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Text(
              widget.drink.description,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 10),
            options(
              'Size',
              widget.drink.volumes.keys.toList(),
              size,
              (value) => setState(() => size = value),
            ),
            if (widget.drink.milkOptions.isNotEmpty)
              options(
                'Milk · alternatives +${formatPrice(widget.drink.milkExtra)} ₸',
                widget.drink.milkOptions,
                milk,
                (value) => setState(() => milk = value),
              ),
            if (widget.drink.syrupOptions.isNotEmpty)
              options(
                'Syrup · extra +${formatPrice(widget.drink.syrupExtra)} ₸',
                widget.drink.syrupOptions,
                syrup,
                (value) => setState(() => syrup = value),
              ),
          ],
        ),
      ),
    ),
  );
}
