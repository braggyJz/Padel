import 'package:material_ui/material_ui.dart';

import '../core/ui.dart';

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
      image = source['image'] ?? 'racket';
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
              for (final s in ['racket', 'balls', 'shoes', 'bag', 'generic'])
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
