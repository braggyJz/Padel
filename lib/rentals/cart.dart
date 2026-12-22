import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../core/ui.dart';

class Cart extends ChangeNotifier {
  final quantities = <String, int>{};
  final pending = ValueNotifier(false);
  @override
  void dispose() {
    pending.dispose();
    super.dispose();
  }

  int days = 1;
  String key = _newKey();
  static String _newKey() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  void change(String id, int quantity) {
    if (quantity <= 0) {
      quantities.remove(id);
    } else {
      quantities[id] = quantity;
    }
    _changed();
  }

  void duration(int value) {
    days = value;
    _changed();
  }

  void clear() {
    quantities.clear();
    days = 1;
    _changed();
  }

  void _changed() {
    key = _newKey();
    notifyListeners();
  }

  int total(Map<String, int> prices) => quantities.entries.fold(
    0,
    (sum, e) => sum + (prices[e.key] ?? 0) * e.value * days,
  );
}

class CartPage extends StatefulWidget {
  final Cart cart;
  const CartPage(this.cart, {super.key});
  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  bool sending = false;
  Future<void> submit(Map<String, Doc> docs) async {
    setState(() => sending = true);
    final cart = widget.cart;
    cart.pending.value = true;
    final payload = {
      'key': cart.key,
      'days': cart.days,
      'items': [
        for (final e in cart.quantities.entries)
          {'id': e.key, 'price': docs[e.key]!['price'], 'quantity': e.value},
      ],
    };
    try {
      await FirebaseFunctions.instance.httpsCallable('reserve').call(payload);
      if (mounted) {
        cart.clear();
        notice(context, 'Equipment reserved. See your rentals for pickup.');
      }
    } catch (e) {
      if (mounted) {
        notice(
          context,
          e is FirebaseFunctionsException ? e.message ?? e.code : e.toString(),
        );
      }
    } finally {
      if (mounted) {
        cart.pending.value = false;
        setState(() => sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Records(
    db.collection('equipment'),
    (rows) => ListenableBuilder(
      listenable: widget.cart,
      builder: (c, _) {
        final cart = widget.cart, docs = {for (final d in rows) d.id: d};
        final valid = cart.quantities.entries.every(
          (e) => docs[e.key] != null && docs[e.key]!['available'] >= e.value,
        );
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Heading('Player desk', 'Rental cart'),
            if (cart.quantities.isEmpty)
              const MessagePanel(
                'Your cart is empty. Add equipment from the catalog.',
                icon: Icons.shopping_bag_outlined,
              )
            else ...[
              for (final e in cart.quantities.entries)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          docs[e.key]?.data()['name'] ?? 'Removed equipment',
                          style: Theme.of(c).textTheme.titleMedium,
                        ),
                        Text(
                          docs[e.key] == null
                              ? 'Remove this item to continue.'
                              : '${money(docs[e.key]!['price'])} / day · ${docs[e.key]!['available']} available',
                        ),
                        Row(
                          children: [
                            IconButton(
                              tooltip: 'Decrease quantity',
                              onPressed: sending
                                  ? null
                                  : () => cart.change(e.key, e.value - 1),
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text('${e.value}'),
                            IconButton(
                              tooltip: 'Increase quantity',
                              onPressed:
                                  !sending &&
                                      docs[e.key] != null &&
                                      e.value < docs[e.key]!['available']
                                  ? () => cart.change(e.key, e.value + 1)
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Remove item',
                              onPressed: sending
                                  ? null
                                  : () => cart.change(e.key, 0),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ListTile(
                title: const Text('Rental days'),
                trailing: DropdownButton<int>(
                  value: cart.days,
                  items: List.generate(
                    30,
                    (i) =>
                        DropdownMenuItem(value: i + 1, child: Text('${i + 1}')),
                  ),
                  onChanged: sending ? null : (v) => cart.duration(v!),
                ),
              ),
              ListTile(
                title: const Text('Rental total'),
                trailing: Text(
                  money(cart.total({for (final d in rows) d.id: d['price']})),
                  style: Theme.of(c).textTheme.titleLarge,
                ),
              ),
              if (!valid)
                const Text('Stock changed. Adjust the quantities above.'),
              FilledButton.icon(
                onPressed: sending || !valid ? null : () => submit(docs),
                icon: const Icon(Icons.check),
                label: Text(sending ? 'Reserving…' : 'Submit rental'),
              ),
            ],
          ],
        );
      },
    ),
  );
}
