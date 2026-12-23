import 'package:material_ui/material_ui.dart';

import 'auth/session.dart';
import 'catalog/catalog.dart';
import 'rentals/cart.dart';
import 'rentals/ledger.dart';
import 'owner/inventory.dart';
import 'core/ui.dart';

class ClubHome extends StatefulWidget {
  final bool owner;
  final String uid;
  const ClubHome({super.key, required this.owner, required this.uid});
  @override
  State<ClubHome> createState() => _ClubHomeState();
}

class _ClubHomeState extends State<ClubHome> {
  final cart = Cart();
  int page = 0;
  @override
  void dispose() {
    cart.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final owner = widget.owner;
    final labels = owner
        ? ['Inventory', 'Rentals', 'Reports']
        : ['Equipment', 'Cart', 'My rentals'];
    final icons = owner
        ? [
            Icons.inventory_2_outlined,
            Icons.assignment_outlined,
            Icons.calendar_month,
          ]
        : [
            Icons.sports_tennis,
            Icons.shopping_bag_outlined,
            Icons.receipt_long,
          ];
    final pages = owner
        ? <Widget>[
            const Inventory(),
            Ledger(uid: widget.uid, owner: true),
            const Reports(),
          ]
        : <Widget>[
            Catalog(cart),
            CartPage(cart),
            Ledger(uid: widget.uid, owner: false),
          ];
    Widget navIcon(int i) {
      if (owner || i != 1) return Icon(icons[i]);
      return ListenableBuilder(
        listenable: cart,
        builder: (_, _) {
          final count = cart.quantities.values.fold(0, (a, b) => a + b);
          return Badge.count(
            count: count,
            isLabelVisible: count > 0,
            child: Icon(icons[i]),
          );
        },
      );
    }

    // Keep cart submission mounted while switching destinations.
    final body = IndexedStack(index: page, children: pages);
    return ValueListenableBuilder<bool>(
      valueListenable: cart.pending,
      builder: (_, pending, child) =>
          AbsorbPointer(absorbing: pending, child: child),
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const Icon(Icons.sports_tennis, color: ink),
              const SizedBox(width: 6),
              const Text(
                'PadelHub',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              if (owner)
                const Text('  /  Owner', style: TextStyle(fontSize: 14)),
            ],
          ),
          actions: [signOutButton()],
        ),
        body: LayoutBuilder(
          builder: (c, b) => Row(
            children: [
              if (b.maxWidth >= 760)
                NavigationRail(
                  selectedIndex: page,
                  onDestinationSelected: (i) => setState(() => page = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (int i = 0; i < 3; i++)
                      NavigationRailDestination(
                        icon: navIcon(i),
                        label: Text(labels[i]),
                      ),
                  ],
                ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1150),
                    child: body,
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: MediaQuery.sizeOf(context).width >= 760
            ? null
            : NavigationBar(
                selectedIndex: page,
                onDestinationSelected: (i) => setState(() => page = i),
                destinations: [
                  for (int i = 0; i < 3; i++)
                    NavigationDestination(icon: navIcon(i), label: labels[i]),
                ],
              ),
      ),
    );
  }
}
