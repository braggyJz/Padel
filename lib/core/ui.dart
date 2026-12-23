import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const ink = Color(0xff101f33);
const lime = Color(0xffc4f34b);
const paper = Color(0xfff7f8f2);
typedef Doc = QueryDocumentSnapshot<Map<String, dynamic>>;
final db = FirebaseFirestore.instance;
String money(int cents) =>
    'EGP ${(cents / 100).toStringAsFixed(cents % 100 == 0 ? 0 : 2)}';
void notice(BuildContext c, String message) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));
ThemeData clubTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: paper,
  colorScheme: ColorScheme.fromSeed(seedColor: ink).copyWith(
    primary: ink,
    onPrimary: Colors.white,
    secondaryContainer: lime,
    onSecondaryContainer: ink,
    surface: paper,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: paper,
    foregroundColor: ink,
    centerTitle: false,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: lime,
      foregroundColor: ink,
      minimumSize: const Size(44, 48),
      textStyle: const TextStyle(fontWeight: FontWeight.w800),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
  ),
);

class Heading extends StatelessWidget {
  final String title, eyebrow;
  const Heading(this.eyebrow, this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            letterSpacing: 2,
            fontWeight: FontWeight.w800,
            color: Color(0xff526548),
          ),
        ),
        Text(
          title,
          style: const TextStyle(
            fontSize: 32,
            letterSpacing: -1.4,
            fontWeight: FontWeight.w900,
            color: ink,
          ),
        ),
      ],
    ),
  );
}

class MessagePanel extends StatelessWidget {
  final String text;
  final IconData icon;
  const MessagePanel(this.text, {this.icon = Icons.sports_tennis, super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: ink),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class Records extends StatefulWidget {
  final Query<Map<String, dynamic>> query;
  final Widget Function(List<Doc>) builder;
  const Records(this.query, this.builder, {super.key});
  @override
  State<Records> createState() => _RecordsState();
}

class _RecordsState extends State<Records> {
  late var stream = widget.query.snapshots();
  @override
  void didUpdateWidget(Records oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) {
      stream = widget.query.snapshots();
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    key: ValueKey(widget.query),
    stream: stream,
    builder: (c, s) {
      if (s.hasError) {
        return MessagePanel(
          'Could not load records. ${s.error}',
          icon: Icons.cloud_off,
        );
      }
      if (!s.hasData) return const LoadingCards();
      return widget.builder(s.requireData.docs);
    },
  );
}

class LoadingCards extends StatelessWidget {
  const LoadingCards({super.key});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const LinearProgressIndicator(),
          ...List.generate(
            3,
            (i) => Container(
              margin: const EdgeInsets.only(top: 12),
              height: 76,
              decoration: BoxDecoration(
                color: const Color(0xffe5e8df),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

const gearImages = <String, String>{
  'racket': 'assets/gear/racket.jpg',
  'racket_power': 'assets/gear/racket_power.jpg',
  'racket_hybrid': 'assets/gear/racket_hybrid.jpg',
  'racket_junior': 'assets/gear/racket_junior.jpg',
  'balls': 'assets/gear/balls.jpg',
  'balls_can': 'assets/gear/balls_can.jpg',
  'balls_bucket': 'assets/gear/balls_bucket.jpg',
  'shoes': 'assets/gear/shoes.jpg',
  'shoes_clay': 'assets/gear/shoes_clay.jpg',
  'shoes_aero': 'assets/gear/shoes_aero.jpg',
  'bag': 'assets/gear/bag.jpg',
  'bag_thermal': 'assets/gear/bag_thermal.jpg',
  'bag_backpack': 'assets/gear/bag_backpack.jpg',
  'overgrip': 'assets/gear/overgrip.jpg',
  'wristband': 'assets/gear/wristband.jpg',
};

class GearImage extends StatelessWidget {
  final String image;
  const GearImage(this.image, {super.key});
  @override
  Widget build(BuildContext context) {
    final path = gearImages[image];
    return path == null
        ? const ColoredBox(
            color: Color(0xffdfe6d6),
            child: Center(child: Icon(Icons.sports_tennis, size: 40)),
          )
        : Image.asset(path, fit: BoxFit.cover);
  }
}
