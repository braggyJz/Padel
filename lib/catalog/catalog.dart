import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/ui.dart';
import '../rentals/cart.dart';

class Catalog extends StatefulWidget {
  final Cart cart;
  const Catalog(this.cart, {super.key});
  @override
  State<Catalog> createState() => _CatalogState();
}

class _CatalogState extends State<Catalog> {
  final search = TextEditingController(), speech = SpeechToText();
  String? category;
  bool listening = false;
  @override
  void dispose() {
    speech.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> voice() async {
    try {
      if (listening) {
        await speech.stop();
        return;
      }
      final ready = await speech.initialize(
        options: [SpeechToText.androidNoBluetooth],
        onStatus: (s) {
          if (mounted) setState(() => listening = s == 'listening');
        },
        onError: (e) {
          if (mounted) {
            setState(() => listening = false);
            notice(context, 'Voice search: ${e.errorMsg}');
          }
        },
      );
      if (!mounted) return;
      if (!ready) {
        notice(
          context,
          'Speech recognition unavailable. Check microphone permission and your Android speech service.',
        );
        return;
      }
      await speech.listen(
        onResult: (r) {
          if (mounted) {
            setState(() {
              search.text = r.recognizedWords;
            });
          }
        },
      );
    } catch (e) {
      if (mounted) notice(context, e.toString());
    }
  }

  Future<void> scan() async {
    await speech.stop();
    if (!mounted) return;
    final code = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const Scanner()),
    );
    if (code != null && mounted) {
      setState(() {
        category = null;
        search.text = code;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Records(
    db.collection('categories').orderBy('name'),
    (cats) => Records(db.collection('equipment').orderBy('name'), (docs) {
      final term = search.text.trim().toLowerCase();
      final names = {for (final d in cats) d.id: d['name']};
      final items = docs
          .where(
            (d) =>
                (category == null || category == d['category']) &&
                (d.id.toLowerCase().contains(term) ||
                    d['name'].toString().toLowerCase().contains(term)),
          )
          .toList();
      return CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: ink,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PADELHUB   /   EQUIPMENT CLUB',
                          style: TextStyle(
                            color: lime,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                            fontSize: 11,
                          ),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'The kit room.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.7,
                          ),
                        ),
                        Text(
                          'Choose your equipment for the court.',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: search,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Search equipment',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (search.text.isNotEmpty)
                                  IconButton(
                                    tooltip: 'Clear search',
                                    onPressed: () =>
                                        setState(() => search.clear()),
                                    icon: const Icon(Icons.close),
                                  ),
                                IconButton(
                                  tooltip: listening
                                      ? 'Stop listening'
                                      : 'Voice search',
                                  onPressed: voice,
                                  icon: Icon(
                                    listening ? Icons.mic : Icons.mic_none,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Scan barcode',
                        onPressed: scan,
                        icon: const Icon(Icons.qr_code_scanner),
                      ),
                    ],
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final id in <String?>[null, ...names.keys])
                          Padding(
                            padding: const EdgeInsets.only(right: 6, top: 8),
                            child: ChoiceChip(
                              label: Text(id == null ? 'All gear' : names[id]),
                              selected: category == id,
                              onSelected: (_) => setState(() => category = id),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Heading(
                    '${items.length} products',
                    category == null
                        ? 'Equipment'
                        : names[category] ?? 'Equipment',
                  ),
                ],
              ),
            ),
          ),
          if (items.isEmpty)
            const SliverToBoxAdapter(
              child: MessagePanel(
                'No matching equipment. Try another search or category.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 320,
                  mainAxisExtent:
                      230 + MediaQuery.textScalerOf(context).scale(24),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: items.length,
                itemBuilder: (c, i) {
                  final item = items[i];
                  final stock = item['available'] as int;
                  return Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    color: Colors.white,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: GearImage(item['image'])),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                          child: Text(
                            (names[item['category']] ?? 'Gear')
                                .toString()
                                .toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.4,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            item['name'],
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 12,
                            right: 4,
                            bottom: 4,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  stock == 0
                                      ? 'Out of stock'
                                      : '${money(item['price'])} / day',
                                ),
                              ),
                              IconButton.filledTonal(
                                tooltip: 'Add ${item['name']} to cart',
                                onPressed: stock <= 0
                                    ? null
                                    : () {
                                        final count =
                                            widget.cart.quantities[item.id] ??
                                            0;
                                        if (count >= stock) {
                                          notice(
                                            c,
                                            'All available units are in your cart.',
                                          );
                                          return;
                                        }
                                        if (count == 0 &&
                                            widget.cart.quantities.length >=
                                                30) {
                                          notice(
                                            c,
                                            'A rental supports 30 different products.',
                                          );
                                          return;
                                        }
                                        widget.cart.change(item.id, count + 1);
                                        notice(
                                          c,
                                          '${item['name']} added to cart.',
                                        );
                                      },
                                icon: const Icon(Icons.add),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      );
    }),
  );
}

class Scanner extends StatefulWidget {
  const Scanner({super.key});
  @override
  State<Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<Scanner> {
  bool done = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scan equipment barcode')),
    body: MobileScanner(
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          final code = barcode.rawValue;
          if (code != null && code.isNotEmpty && !done) {
            done = true;
            Navigator.pop(context, code);
            break;
          }
        }
      },
      errorBuilder: (c, e) => MessagePanel(
        'Camera unavailable. Check camera permission.\n${e.errorCode.name}',
        icon: Icons.no_photography,
      ),
    ),
  );
}
