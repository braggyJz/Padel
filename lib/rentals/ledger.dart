import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/ui.dart';

class Ledger extends StatelessWidget {
  final bool owner;
  final String uid;
  const Ledger({super.key, required this.owner, required this.uid});
  @override
  Widget build(BuildContext context) {
    final rentals = db.collection('rentals');
    return Records(owner ? rentals : rentals.where('uid', isEqualTo: uid), (
      rows,
    ) {
      final sorted = rows.toList()
        ..sort(
          (a, b) => ((b['created'] as Timestamp?) ?? Timestamp.now()).compareTo(
            (a['created'] as Timestamp?) ?? Timestamp.now(),
          ),
        );
      return ListView.builder(
        padding: const EdgeInsets.all(18),
        itemCount: sorted.isEmpty ? 2 : sorted.length + 1,
        itemBuilder: (c, i) {
          if (i == 0) {
            return Heading(
              owner ? 'Facility operations' : 'Player desk',
              owner ? 'Rental processing' : 'My rentals',
            );
          }
          if (sorted.isEmpty) {
            return const MessagePanel(
              'Rentals will appear here after checkout.',
            );
          }
          return RentalCard(
            sorted[i - 1],
            owner: owner,
            key: ValueKey(sorted[i - 1].id),
          );
        },
      );
    });
  }
}

class RentalCard extends StatefulWidget {
  final Doc doc;
  final bool owner;
  const RentalCard(this.doc, {super.key, required this.owner});
  @override
  State<RentalCard> createState() => _RentalCardState();
}

class _RentalCardState extends State<RentalCard> {
  bool busy = false;
  Future<void> advance(String status) async {
    setState(() => busy = true);
    try {
      final ref = db.collection('rentals').doc(widget.doc.id);
      await db.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final rental = snap.data();
        if (rental == null) {
          throw StateError('Rental missing.');
        }
        if (rental['status'] == status) return;
        final returning = status == 'Returned';
        final expected = returning ? 'Collected' : 'Reserved';
        if (rental['status'] != expected) {
          throw StateError('Rental status changed.');
        }
        final rawItems = List<Map<String, dynamic>>.from(
          (rental['items'] as List).map(
            (item) => Map<String, dynamic>.from(item as Map),
          ),
        );
        final refs = <DocumentReference<Map<String, dynamic>>>[];
        final stockUpdates = <Map<String, int>>[];
        if (returning) {
          for (final item in rawItems) {
            final eqRef = db.collection('equipment').doc(item['id'] as String);
            final eqSnap = await tx.get(eqRef);
            final eqData = eqSnap.data();
            final qty = item['quantity'] as int;
            if (eqData == null || (eqData['out'] as int) < qty) {
              throw StateError('Stock record is inconsistent.');
            }
            refs.add(eqRef);
            stockUpdates.add({
              'available': (eqData['available'] as int) + qty,
              'out': (eqData['out'] as int) - qty,
            });
          }
        }
        for (var i = 0; i < refs.length; i++) {
          tx.update(refs[i], stockUpdates[i]);
        }
        final units = rawItems.fold<int>(
          0,
          (sum, item) => sum + (item['quantity'] as int),
        );
        tx.update(ref, {
          'status': status,
          'updated': FieldValue.serverTimestamp(),
        });
        tx.set(db.collection('events').doc('${ref.id}_$status'), {
          'rental': ref.id,
          'email': rental['email'] ?? '',
          'type': status,
          'total': rental['total'],
          'units': units,
          'at': FieldValue.serverTimestamp(),
        });
      });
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
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.doc, status = d['status'];
    final date = ((d['created'] as Timestamp?) ?? Timestamp.now()).toDate();
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(label: Text(status)),
                Text(MaterialLocalizations.of(context).formatMediumDate(date)),
              ],
            ),
            if (widget.owner)
              Text(d['email'], style: Theme.of(context).textTheme.titleMedium),
            for (final item in d['items'])
              Text(
                '${item['quantity']} × ${item['name']} · ${money(item['price'])} / day',
              ),
            const Divider(),
            Text(
              '${d['days']} day(s)   ·   ${money(d['total'])}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (widget.owner && status != 'Returned')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: FilledButton(
                  onPressed: busy
                      ? null
                      : () => advance(
                          status == 'Reserved' ? 'Collected' : 'Returned',
                        ),
                  child: Text(
                    status == 'Reserved' ? 'Record pickup' : 'Record return',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class Reports extends StatefulWidget {
  const Reports({super.key});
  @override
  State<Reports> createState() => _ReportsState();
}

class _ReportsState extends State<Reports> {
  DateTime date = DateUtils.dateOnly(DateTime.now());
  Future<void> choose() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) setState(() => date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final end = DateTime(date.year, date.month, date.day + 1);
    final local = MaterialLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Heading('Facility operations', 'Daily transactions'),
              OutlinedButton.icon(
                onPressed: choose,
                icon: const Icon(Icons.event),
                label: Text(local.formatFullDate(date)),
              ),
            ],
          ),
        ),
        Expanded(
          child: Records(
            db
                .collection('events')
                .where('at', isGreaterThanOrEqualTo: Timestamp.fromDate(date))
                .where('at', isLessThan: Timestamp.fromDate(end))
                .orderBy('at', descending: true),
            (rows) {
              if (rows.isEmpty) {
                return const MessagePanel(
                  'No pickups or returns on this date.',
                  icon: Icons.event_available,
                );
              }
              final pickups = rows.where((d) => d['type'] == 'Collected');
              final value = pickups.fold<int>(
                0,
                (subtotal, d) => subtotal + (d['total'] as int),
              );
              return ListView(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                children: [
                  Card(
                    color: ink,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Text(
                        '${pickups.length} pickups  ·  ${rows.length - pickups.length} returns\nRental value  ${money(value)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  for (final d in rows)
                    ListTile(
                      leading: Icon(
                        d['type'] == 'Collected'
                            ? Icons.outbox
                            : Icons.move_to_inbox,
                      ),
                      title: Text('${d['type']} · ${d['units']} unit(s)'),
                      subtitle: Text(
                        '${d['email']}\n${local.formatTimeOfDay(TimeOfDay.fromDateTime(((d['at'] as Timestamp?) ?? Timestamp.now()).toDate()))} · ${money(d['total'])}',
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
