import '../utils/format_price.dart';
import '../providers/settings_provider.dart';
import '../data/auth_store.dart';

import 'package:flutter/material.dart';

import '../models/drink.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/cart_bloc.dart';
import '../data/order_store.dart';
import '../models/user.dart';
import 'cart_screen.dart';
import 'drink_detail_screen.dart';
import 'favorites_screen.dart';
import 'login_screen.dart';
import 'menu_screen.dart';
import 'profile_screen.dart';

class RootScreen extends StatefulWidget {
  const RootScreen({super.key, required this.user});
  final User user;
  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  int tab = 0;
  final favorites = <String, Drink>{};
  final ratings = <String, double>{};
  CartBloc get cartBloc => context.read<CartBloc>();

  bool busy = false;
  @override
  void initState() {
    super.initState();
    context.read<SettingsProvider>().selectAccount(
      widget.user.id,
      widget.user.name,
    );
    restoreRewards();
  }

  Future<void> restoreRewards() async {
    try {
      final rows = await OrderStore.history(limit: 1);
      if (mounted && rows.isNotEmpty && !busy) {
        setState(() => stamps = rows.first.stamps);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not load rewards.'),
            action: SnackBarAction(label: 'Retry', onPressed: restoreRewards),
          ),
        );
      }
    }
  }

  void history() {
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Order history'),
        content: SizedBox(
          width: 400,
          height: 320,
          child: FutureBuilder(
            future: OrderStore.history(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: () {
                      Navigator.pop(dialog);
                      history();
                    },
                    child: const Text('Retry'),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = snapshot.data!
                  .where((o) => o.items.isNotEmpty)
                  .toList();
              if (rows.isEmpty) {
                return const Center(child: Text('No orders yet'));
              }
              return ListView(
                children: [
                  for (final o in rows)
                    ListTile(
                      title: Text(
                        'Order #${o.number} • ₸${formatPrice(o.total)}',
                      ),
                      subtitle: Text([o.date, ...o.items].join('\n')),
                    ),
                ],
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  int stamps = 0;

  void toggleFavorite(Drink drink) {
    setState(() {
      if (favorites.containsKey(drink.id)) {
        favorites.remove(drink.id);
      } else {
        favorites[drink.id] = drink;
      }
    });
  }

  void changeRating(Drink drink, double value) => setState(() {
    ratings[drink.id] = value.round().clamp(1, 5).toDouble();
  });
  void clearRating(Drink drink) => setState(() {
    ratings.remove(drink.id);
  });
  Future<bool> reset() async {
    if (busy) return false;
    busy = true;
    try {
      await OrderStore.save([]);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reset failed. Please retry.')),
        );
      }
      return false;
    } finally {
      busy = false;
    }
    if (!mounted) return false;
    setState(() {
      favorites.clear();
      ratings.clear();
      stamps = 0;
    });
    return true;
  }

  void openDrink(Drink drink) {
    if (busy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Finish the current operation before opening a drink.'),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DrinkDetailScreen(
          drink: drink,
          liked: favorites.containsKey(drink.id),
          rating: ratings[drink.id] ?? drink.rating,
          rated: ratings.containsKey(drink.id),
          onFavorite: () => toggleFavorite(drink),
          onRatingChanged: (value) => changeRating(drink, value),
          onRatingCleared: () => clearRating(drink),
          onAddToCart: (item) {
            setState(() {
              cartBloc.add(AddProductEvent(item));
              tab = 0;
            });
            Navigator.pop(context, true);
          },
        ),
      ),
    );
  }

  void openCart() => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (cartContext) => CartScreen(
        stamps: stamps,
        navigationBar: buildNavigationBar((value) {
          setState(() => tab = value);
          Navigator.of(cartContext).pop();
        }),
        onCheckout: () async {
          final cart = cartBloc.state.items;
          if (cart.isEmpty || busy) return;
          busy = true;
          final navigator = Navigator.of(cartContext);
          showDialog<void>(
            context: cartContext,
            barrierDismissible: false,
            builder: (_) => const PopScope(
              canPop: false,
              child: Center(child: CircularProgressIndicator()),
            ),
          );
          late final OrderReceipt order;
          try {
            order = await OrderStore.save(cart);
          } catch (_) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Order not confirmed. Check history before retrying.',
                  ),
                ),
              );
            }
            return;
          } finally {
            busy = false;
            if (navigator.mounted) navigator.pop();
          }
          if (!mounted || !cartContext.mounted) return;
          setState(() {
            stamps = order.stamps;
            cartBloc.add(const ClearCartEvent());
            tab = 0;
          });
          Navigator.of(cartContext).pop();
          showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text('Order #${order.number} confirmed'),
              content: Text(
                '${order.items.length} drinks • ₸${formatPrice(order.total)}\n${order.discount > 0 ? 'Reward applied: ₸${formatPrice(order.discount)}\n' : ''}Stamps: $stamps/10',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final screens = [
      HeroMode(
        enabled: tab == 0,
        child: MenuScreen(onDrinkTap: openDrink),
      ),
      FavoritesScreen(drinks: favorites.values.toList(), onDrinkTap: openDrink),
      ProfileScreen(
        user: widget.user,
        stamps: stamps,
        favoritesCount: favorites.length,
        ratingsGiven: ratings.length,
        onHistory: history,
        onReset: reset,
        onLogout: () async {
          try {
            await AuthStore.clearSession();
          } catch (_) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Could not log out. Please try again.'),
              ),
            );
            return;
          }
          if (!context.mounted) return;
          cartBloc.add(const ClearCartEvent());
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (_) => false,
          );
        },
      ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text("Kasim Coffee"),
        actions: [
          IconButton(
            tooltip: "Open cart",
            onPressed: openCart,
            icon: BlocBuilder<CartBloc, CartState>(
              buildWhen: (previous, current) => previous.count != current.count,
              builder: (context, cart) => Badge(
                label: Text('${cart.count}'),
                child: const Icon(Icons.shopping_bag_outlined),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(index: tab, children: screens),
      floatingActionButton: tab == 0
          ? BlocBuilder<CartBloc, CartState>(
              builder: (context, cart) => FloatingActionButton.extended(
                tooltip: 'Open cart',
                onPressed: openCart,
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                shape: const StadiumBorder(),
                icon: const Icon(Icons.shopping_bag_outlined),
                label: Text('₸${formatPrice(cart.totalPrice)}'),
              ),
            )
          : null,
      bottomNavigationBar: buildNavigationBar(
        (value) => setState(() => tab = value),
      ),
    );
  }

  Widget buildNavigationBar(ValueChanged<int> onSelected) => NavigationBar(
    selectedIndex: tab,
    onDestinationSelected: onSelected,
    destinations: const [
      NavigationDestination(
        icon: Icon(Icons.local_cafe_outlined),
        selectedIcon: Icon(Icons.local_cafe),
        label: 'Menu',
      ),
      NavigationDestination(
        icon: Icon(Icons.favorite_border),
        selectedIcon: Icon(Icons.favorite),
        label: 'Favorites',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline),
        selectedIcon: Icon(Icons.person),
        label: 'Profile',
      ),
    ],
  );
}
