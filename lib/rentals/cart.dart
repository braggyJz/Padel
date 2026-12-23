import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
    final entries = cart.quantities.entries.toList();
    final days = cart.days;
    final key = cart.key;
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw StateError('Sign in to reserve equipment.');
      }
      if (days < 1 || days > 30) {
        throw StateError('Choose 1–30 rental days.');
      }
      if (entries.isEmpty || entries.length > 30) {
        throw StateError('Choose 1–30 different products.');
      }
      final expectedPrices = {
        for (final e in entries) e.key: docs[e.key]!['price'] as int,
      };
      final rentalRef = db.collection('rentals').doc('${user.uid}_$key');
      await db.runTransaction((tx) async {
        final existing = await tx.get(rentalRef);
        if (existing.exists) return;
        final refs = <DocumentReference<Map<String, dynamic>>>[];
        final snaps = <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final e in entries) {
          final ref = db.collection('equipment').doc(e.key);
          refs.add(ref);
          snaps.add(await tx.get(ref));
        }
        final items = <Map<String, dynamic>>[];
        final stockUpdates = <Map<String, int>>[];
        var total = 0;
        for (var i = 0; i < entries.length; i++) {
          final e = entries[i];
          final data = snaps[i].data();
          if (data == null || (data['available'] as int) < e.value) {
            throw StateError('Insufficient stock for ${e.key}');
          }
          final price = data['price'] as int;
          if (price != expectedPrices[e.key]) {
            throw StateError('Price changed. Review your cart.');
          }
          final available = data['available'] as int;
          final out = data['out'] as int;
          items.add({
            'id': e.key,
            'name': data['name'],
            'price': price,
            'quantity': e.value,
          });
          stockUpdates.add({
            'available': available - e.value,
            'out': out + e.value,
          });
          total += price * e.value * days;
        }
        for (var i = 0; i < refs.length; i++) {
          tx.update(refs[i], stockUpdates[i]);
        }
        tx.set(rentalRef, {
          'uid': user.uid,
          'email': user.email ?? '',
          'items': items,
          'days': days,
          'total': total,
          'status': 'Reserved',
          'created': FieldValue.serverTimestamp(),
        });
      });
      if (mounted) {
        cart.clear();
        notice(context, 'Equipment reserved. See your rentals for pickup.');
      }
    } catch (e) {
      if (mounted) {
        final message = e is FirebaseException
            ? e.message ?? e.code
            : e is StateError
            ? e.message
            : e.toString();
        notice(context, message);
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
