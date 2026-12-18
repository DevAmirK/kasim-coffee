import 'order_history.dart';
import '../widgets/order_details.dart';

import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../widgets/coffee_art.dart';
import '../utils/format_price.dart';
import '../providers/settings_provider.dart';
import '../data/auth_store.dart';
import '../data/favorite_store.dart';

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
  bool favoritesLoaded = false;
  bool loadingFavorites = false;
  bool savingFavorite = false;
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
    scoresReady = loadScores();
    restoreOrders();
    restoreRewards();
    restoreFavorites();
  }

  Future<void> restoreFavorites() async {
    if (loadingFavorites || busy) return;
    loadingFavorites = true;
    try {
      final drinks = await FavoriteStore.load(widget.user.id);
      if (!mounted) return;
      setState(() {
        favorites.addEntries(drinks.map((drink) => MapEntry(drink.id, drink)));
        favoritesLoaded = true;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not load favorites.'),
            action: SnackBarAction(label: 'Retry', onPressed: restoreFavorites),
          ),
        );
      }
    } finally {
      loadingFavorites = false;
    }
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

  final activeOrders = ValueNotifier<List<ActiveOrder>>([]);
  late final preferences = context.read<SettingsProvider>().storage.preferences;
  String get orderPrefix => 'pickup.${widget.user.id}.';

  Future<void> restoreOrders() async {
    final ids = preferences
        .getKeys()
        .where((key) => key.startsWith(orderPrefix))
        .map((key) => int.parse(key.substring(orderPrefix.length)))
        .toList();
    if (ids.isEmpty) return;
    try {
      final rows = await OrderStore.active(ids);
      if (!mounted) return;
      for (final row in rows) {
        final time = preferences.getInt('$orderPrefix${row.sequence}');
        if (time != null && tracking(row) == null) {
          track(row, DateTime.fromMillisecondsSinceEpoch(time));
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not restore active orders'),
            action: SnackBarAction(label: 'Retry', onPressed: restoreOrders),
          ),
        );
      }
    }
  }

  ActiveOrder? tracking(OrderReceipt order) => activeOrders.value
      .where((item) => item.receipt.sequence == order.sequence)
      .firstOrNull;
  void track(OrderReceipt order, DateTime start) {
    final active = ActiveOrder(order, start, () {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: OrderStage.ready.color,
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Order #${order.number} is ready for pickup!',
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
    });
    activeOrders.value = [active, ...activeOrders.value]
      ..sort((a, b) => b.receipt.sequence.compareTo(a.receipt.sequence));
  }

  Future<void> details(OrderReceipt order) async {
    final active = tracking(order);
    final pickedUp = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => OrderDetails(order, active: active)),
    );
    if (!mounted || pickedUp != true || active == null) return;
    await preferences.remove('$orderPrefix${order.sequence}');
    if (!mounted) return;
    activeOrders.value = activeOrders.value
        .where((item) => item != active)
        .toList();
    active.dispose();
  }

  void history() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            OrderHistory(activeOrders: activeOrders, onOpen: details),
      ),
    );
  }

  @override
  void dispose() {
    for (final item in activeOrders.value) {
      item.dispose();
    }
    activeOrders.dispose();
    super.dispose();
  }

  int stamps = 0;

  Future<bool?> toggleFavorite(Drink drink) async {
    if (busy || savingFavorite) return null;
    savingFavorite = true;
    try {
      if (!favoritesLoaded) await restoreFavorites();
      if (!mounted || !favoritesLoaded) return null;
      final liked = !favorites.containsKey(drink.id);
      await FavoriteStore.setFavorite(widget.user.id, drink.id, liked);
      if (!mounted) return null;
      setState(() {
        if (liked) {
          favorites[drink.id] = drink;
        } else {
          favorites.remove(drink.id);
        }
      });
      return liked;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not update favorites. Try again.'),
          ),
        );
      }
      return null;
    } finally {
      savingFavorite = false;
    }
  }

  final scores = <String, ({int points, int votes})>{};
  late Future<void> scoresReady;
  bool voting = false;
  Future<void> loadScores() async {
    try {
      final rows = await Supabase.instance.client.rpc('drink_scores') as List;
      if (!mounted) return;
      setState(() {
        ratings.clear();
        scores.clear();
        for (final row in rows) {
          final id = row['drink_id'] as String;
          scores[id] = (
            points: row['points'] as int,
            votes: row['votes'] as int,
          );
          if (row['mine'] != null) {
            ratings[id] = (row['mine'] as num).toDouble();
          }
        }
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ratings unavailable. Open a drink to retry.'),
          ),
        );
      }
    }
  }

  double average(Drink drink) {
    final score = scores[drink.id];
    final mine = ratings[drink.id];
    if (score == null) return drink.rating;
    return (score.points + (mine ?? 0)) /
        (score.votes + (mine == null ? 0 : 1));
  }

  Future<bool> vote(String id, double? value) async {
    if (voting || busy) return false;
    voting = true;
    try {
      final table = Supabase.instance.client.from('drink_ratings');
      if (value == null) {
        await table.delete().eq('user_id', widget.user.id).eq('drink_id', id);
      } else {
        await table.upsert({
          'drink_id': id,
          'user_id': widget.user.id,
          'stars': value.round(),
        }, onConflict: 'user_id,drink_id');
      }
      if (mounted) {
        setState(() {
          if (value == null) {
            ratings.remove(id);
          } else {
            ratings[id] = value;
          }
        });
      }
      return true;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save rating. Try again.')),
        );
      }
      return false;
    } finally {
      voting = false;
    }
  }

  Future<bool> reset() async {
    await scoresReady;
    if (!mounted || voting || busy || savingFavorite || loadingFavorites) {
      return false;
    }
    busy = true;
    try {
      await OrderStore.resetProgress();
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

  void openDrink(Drink drink) async {
    await scoresReady;
    if (!mounted) return;
    if (scores.isEmpty) {
      scoresReady = loadScores();
      await scoresReady;
    }
    if (!mounted) return;
    if (busy || loadingFavorites || savingFavorite) {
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
          points: scores[drink.id]?.points,
          votes: scores[drink.id]?.votes,
          saveVote: (value) => vote(drink.id, value),
          onRatingChanged: (_) {},
          onRatingCleared: () {},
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
          final start = DateTime.now();
          track(order, start);
          preferences.setInt(
            '$orderPrefix${order.sequence}',
            start.millisecondsSinceEpoch,
          );
          details(order);
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final screens = [
      HeroMode(
        enabled: tab == 0,
        child: MenuScreen(onDrinkTap: openDrink, average: average),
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
    return CoffeeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          centerTitle: false,
          title: Row(
            children: [
              CustomPaint(
                size: Size.square(36),
                painter: CoffeeCup(
                  logo: true,
                  dark: Theme.of(context).brightness == Brightness.dark,
                ),
              ),
              SizedBox(width: 8),
              Flexible(
                child: Text(
                  "Kasim Coffee",
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: "Open cart",
              onPressed: openCart,
              icon: BlocBuilder<CartBloc, CartState>(
                buildWhen: (previous, current) =>
                    previous.count != current.count,
                builder: (context, cart) => Badge(
                  isLabelVisible: cart.count > 0,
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
                builder: (context, cart) => cart.count == 0
                    ? const SizedBox.shrink()
                    : FloatingActionButton.extended(
                        tooltip: 'Open cart',
                        onPressed: openCart,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor: Theme.of(context)
                            .colorScheme
                            .onPrimary,
                        shape: const StadiumBorder(),
                        icon: const Icon(Icons.shopping_bag_outlined),
                        label: Text('₸${formatPrice(cart.totalPrice)}'),
                      ),
              )
            : null,
        bottomNavigationBar: buildNavigationBar(
          (value) => setState(() => tab = value),
        ),
      ),
    );
  }

  Widget buildNavigationBar(ValueChanged<int> onSelected) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ValueListenableBuilder(
        valueListenable: activeOrders,
        builder: (context, orders, _) {
          if (orders.isEmpty) return const SizedBox.shrink();
          return SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: orders.length,
              itemExtent:
                  MediaQuery.sizeOf(context).width *
                  (orders.length > 1 ? 0.87 : 1),
              itemBuilder: (context, index) {
                final item = orders[index];
                return ValueListenableBuilder(
                  valueListenable: item,
                  builder: (context, stage, _) => Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    color: stage.color,
                    child: ListTile(
                      textColor: Colors.white,
                      iconColor: Colors.white,
                      leading: Icon(stage.icon),
                      title: Text(
                        stage.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        'Order #${item.receipt.number}  ·  ${formatPrice(item.receipt.total)} ₸',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => details(item.receipt),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: onSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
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
      ),
    ],
  );
}
