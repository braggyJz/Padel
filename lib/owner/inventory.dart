import 'package:material_ui/material_ui.dart';

import '../core/ui.dart';

const _demoCategories = [
  ('rackets', 'Rackets'),
  ('balls', 'Balls'),
  ('shoes', 'Shoes'),
  ('bags', 'Bags'),
  ('accessories', 'Accessories'),
];

const _demoProducts = [
  ('PH1001', 'Carbon Control', 'rackets', 12000, 8, 'racket'),
  ('PH1005', 'Pro Diamond Power', 'rackets', 15000, 6, 'racket_power'),
  ('PH1006', 'Apex Hybrid 3K', 'rackets', 13500, 5, 'racket_hybrid'),
  ('PH1007', 'Club Light Junior', 'rackets', 8000, 10, 'racket_junior'),
  ('PH1017', 'Vortex Carbon 12K', 'rackets', 16000, 4, 'racket_power'),
  ('PH1018', 'Spin Master Soft', 'rackets', 11000, 7, 'racket_hybrid'),
  ('PH1002', 'Match Ball Trio', 'balls', 2500, 20, 'balls'),
  ('PH1008', 'Pro Tour Pressurized Can', 'balls', 3500, 18, 'balls_can'),
  ('PH1009', 'Training Bucket (24 Balls)', 'balls', 9000, 4, 'balls_bucket'),
  ('PH1019', 'Speed Court Can (3x)', 'balls', 3000, 15, 'balls_can'),
  ('PH1003', 'Court Sprint · EU 42', 'shoes', 8500, 4, 'shoes'),
  ('PH1010', 'Clay Grip Pro · EU 40', 'shoes', 8500, 5, 'shoes_clay'),
  ('PH1011', 'Clay Grip Pro · EU 44', 'shoes', 8500, 4, 'shoes_clay'),
  ('PH1012', 'Aero Cushion · EU 39', 'shoes', 9500, 3, 'shoes_aero'),
  ('PH1020', 'Court Sprint · EU 43', 'shoes', 8500, 4, 'shoes'),
  ('PH1004', 'Tour Carryall', 'bags', 4500, 6, 'bag'),
  ('PH1013', 'Thermal Pro Paletero', 'bags', 6500, 5, 'bag_thermal'),
  ('PH1014', 'Court Sling Backpack', 'bags', 4000, 7, 'bag_backpack'),
  ('PH1021', 'Team Duffel XL', 'bags', 7000, 3, 'bag_thermal'),
  ('PH1015', 'Pro Overgrip Pack (3x)', 'accessories', 2000, 25, 'overgrip'),
  ('PH1016', 'Wristband & Frame Protector', 'accessories', 3000, 15, 'wristband'),
  ('PH1022', 'Shockout Anti-Vibration Kit', 'accessories', 3500, 12, 'overgrip'),
];

class Inventory extends StatelessWidget {
  const Inventory({super.key});
  Future<void> category(BuildContext c) async {
    String name = '';
    final result = await showDialog<String>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: const Text('Create category'),
        content: TextField(
          autofocus: true,
          maxLength: 60,
          decoration: const InputDecoration(labelText: 'Category name'),
          onChanged: (v) => name = v.trim(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, name),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (result == null || !c.mounted) return;
    if (result.isEmpty) {
      notice(c, 'Enter a category name.');
      return;
    }
    final ref = db
        .collection('categories')
        .doc(Uri.encodeComponent(result.toLowerCase()).replaceAll('.', '%2E'));
    try {
      await db.runTransaction((tx) async {
        if ((await tx.get(ref)).exists) {
          throw StateError('Category already exists.');
        }
        tx.set(ref, {'name': result});
      });
    } catch (e) {
      if (c.mounted) notice(c, e.toString());
    }
  }

  Future<void> seedDemo(BuildContext c) async {
    try {
      await Future.wait([
        for (final (id, name) in _demoCategories)
          () async {
            final catRef = db.collection('categories').doc(id);
            if (!(await catRef.get()).exists) {
              await catRef.set({'name': name});
            }
          }(),
      ]);
      await Future.wait([
        for (final (id, name, category, price, available, image)
            in _demoProducts)
          () async {
            final eqRef = db.collection('equipment').doc(id);
            final snap = await eqRef.get();
            if (!snap.exists) {
              await eqRef.set({
                'name': name,
                'category': category,
                'price': price,
                'available': available,
                'out': 0,
                'image': image,
              });
            } else if (snap.data()?['image'] != image) {
              await eqRef.update({'image': image});
            }
          }(),
      ]);
      if (c.mounted) notice(c, 'Catalog and photos updated.');
    } catch (e) {
      if (c.mounted) notice(c, 'Could not load demo catalog. $e');
    }
  }

  Future<void> remove(BuildContext c, Doc doc) async {
    final yes = await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${doc['name']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await doc.reference.delete();
    } catch (e) {
      if (c.mounted) {
        notice(
          c,
          'Could not delete equipment. Return outstanding units first. $e',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Records(
    db.collection('categories').orderBy('name'),
    (cats) => Records(db.collection('equipment').orderBy('name'), (docs) {
      void edit([Doc? doc]) => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => EquipmentForm(cats: cats, item: doc),
        ),
      );
      final byId = {for (final d in docs) d.id: d};
      final needsSync = _demoProducts.any(
        (p) => byId[p.$1] == null || byId[p.$1]!['image'] != p.$6,
      );
      return ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Heading('Facility operations', 'Inventory'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: cats.isEmpty ? null : () => edit(),
                icon: const Icon(Icons.add),
                label: const Text('Add equipment'),
              ),
              OutlinedButton(
                onPressed: () => category(context),
                child: const Text('Create category'),
              ),
              if (needsSync)
                OutlinedButton.icon(
                  onPressed: () => seedDemo(context),
                  icon: const Icon(Icons.cloud_download_outlined),
                  label: Text(
                    docs.isEmpty
                        ? 'Load demo catalog'
                        : 'Update catalog & photos',
                  ),
                ),
            ],
          ),
          if (docs.isEmpty)
            const MessagePanel(
              'Create a category, then add your first piece of equipment.',
            ),
          for (final d in docs)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Card(
                child: ListTile(
                  isThreeLine: true,
                  leading: SizedBox(
                    width: 50,
                    height: 54,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: GearImage(d['image']),
                    ),
                  ),
                  title: Text(d['name']),
                  subtitle: Text(
                    '${money(d['price'])} / day · ${d.id}\n${d['available']} available · ${d['out']} reserved or out',
                  ),
                  onTap: () => edit(d),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'edit') {
                        edit(d);
                      } else {
                        remove(context, d);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(
                        value: 'delete',
                        enabled: d['out'] == 0,
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    }),
  );
}

class EquipmentForm extends StatefulWidget {
  final List<Doc> cats;
  final Doc? item;
  const EquipmentForm({super.key, required this.cats, this.item});
  @override
  State<EquipmentForm> createState() => _EquipmentFormState();
}

class _EquipmentFormState extends State<EquipmentForm> {
  final form = GlobalKey<FormState>();
  late final source = widget.item?.data() ?? {};
  late String name = source['name'] ?? '',
      id = widget.item?.id ?? '',
      price = ((source['price'] ?? 0) / 100).toStringAsFixed(2),
      qty = (source['available'] ?? 0).toString(),
      cat = source['category'] ?? widget.cats.first.id,
      image =
          (source['image'] == 'generic' ||
              gearImages.containsKey(source['image']))
          ? source['image'] as String
          : 'racket';
  bool busy = false;
  String? error;
  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    final ref = db.collection('equipment').doc(id.trim());
    try {
      await db.runTransaction((tx) async {
        final existing = await tx.get(ref);
        if (widget.item == null && existing.exists) {
          throw StateError('Barcode already belongs to equipment.');
        }
        if (widget.item != null &&
            (!existing.exists ||
                source.keys.any((k) => source[k] != existing.data()![k]))) {
          throw StateError(
            'Inventory changed. Reopen the item to edit current values.',
          );
        }
        tx.set(ref, {
          'name': name.trim(),
          'category': cat,
          'image': image,
          'price': (double.parse(price) * 100).round(),
          'available': int.parse(qty),
          'out': source['out'] ?? 0,
        });
      });
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.item == null ? 'Add equipment' : 'Edit equipment'),
    ),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextFormField(
            initialValue: name,
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'Equipment name'),
            onChanged: (v) => name = v,
            validator: (v) => v!.trim().isEmpty ? 'Enter a name' : null,
          ),
          TextFormField(
            initialValue: id,
            enabled: widget.item == null,
            decoration: const InputDecoration(
              labelText: 'Barcode',
              helperText: 'Letters, digits, underscore or hyphen',
            ),
            onChanged: (v) => id = v,
            validator: (v) =>
                RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(v!.trim())
                ? null
                : 'Enter a valid barcode',
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: cat,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              for (final d in widget.cats)
                DropdownMenuItem(value: d.id, child: Text(d['name'])),
            ],
            onChanged: (v) => cat = v!,
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: image,
            decoration: const InputDecoration(labelText: 'Equipment image'),
            items: [
              for (final s in [...gearImages.keys, 'generic'])
                DropdownMenuItem(value: s, child: Text(s)),
            ],
            onChanged: (v) => setState(() => image = v!),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(height: 110, child: GearImage(image)),
          ),
          TextFormField(
            initialValue: price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Daily price (EGP)'),
            onChanged: (v) => price = v,
            validator: (v) =>
                RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(v!) &&
                    (double.tryParse(v) ?? 0) > 0 &&
                    double.parse(v) <= 100000
                ? null
                : 'Enter 0.01–100,000 EGP',
          ),
          const SizedBox(height: 14),
          TextFormField(
            initialValue: qty,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Units available now'),
            onChanged: (v) => qty = v,
            validator: (v) {
              final n = int.tryParse(v ?? '');
              final limit = 100000 - (source['out'] as int? ?? 0);
              return n != null && n >= 0 && n <= limit
                  ? null
                  : 'Enter 0–100,000 units';
            },
          ),
          if (error != null) Text(error!),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? 'Saving…' : 'Save equipment'),
          ),
        ],
      ),
    ),
  );
}
