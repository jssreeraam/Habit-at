import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const gold = Color(0xFFF7D94C), card = Color(0xFF111111), chip = Color(0xFF1C1C1C), grey = Color(0xFF8A8A8A);
const icons = [Icons.directions_run, Icons.menu_book, Icons.water_drop, Icons.fitness_center, Icons.bedtime, Icons.self_improvement, Icons.code, Icons.vpn_key];
const palette = [0xFFF7D94C, 0xFF1ED6A0, 0xFFFF6B6B, 0xFF6CB4FF, 0xFFB98CFF, 0xFFFF9F43];
const months = ['January','February','March','April','May','June','July','August','September','October','November','December'];
const wd = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];

String key(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime today() { final n = DateTime.now(); return DateTime(n.year, n.month, n.day); }
DateTime back(DateTime d, [int n = 1]) => DateTime(d.year, d.month, d.day - n);
String ord(int n) => '$n${(n % 100 >= 11 && n % 100 <= 13) ? 'th' : ['th','st','nd','rd','th','th','th','th','th','th'][n % 10]}';

class Habit {
  String id, title, desc; int color, icon; bool quit; DateTime created; Set<String> done;
  Habit({required this.id, required this.title, this.desc = '', this.color = 0xFFF7D94C, this.icon = 0, this.quit = false, DateTime? created, Set<String>? done})
      : created = created ?? today(), done = done ?? {};
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'desc': desc, 'color': color, 'icon': icon, 'quit': quit, 'created': key(created), 'done': done.toList()};
  factory Habit.fromJson(Map<String, dynamic> j) => Habit(id: j['id'], title: j['title'], desc: j['desc'], color: j['color'], icon: j['icon'], quit: j['quit'], created: DateTime.parse(j['created']), done: Set<String>.from(j['done']));
  int get streak {
    var d = today(); if (!done.contains(key(d))) d = back(d);
    var n = 0; while (done.contains(key(d))) { n++; d = back(d); } return n;
  }
  int get best {
    final l = done.toList()..sort(); int b = 0, c = 0; DateTime? p;
    for (final k in l) { final d = DateTime.parse(k); c = (p != null && back(d) == p) ? c + 1 : 1; if (c > b) b = c; p = d; }
    return b;
  }
  DateTime? get last { if (done.isEmpty) return null; return DateTime.parse((done.toList()..sort()).last); }
}

class Store extends ChangeNotifier {
  List<Habit> habits = [];
  Future<void> load() async {
    final s = (await SharedPreferences.getInstance()).getString('h');
    if (s != null) habits = (jsonDecode(s) as List).map((e) => Habit.fromJson(e)).toList();
  }
  void change(void Function() f) {
    f(); notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setString('h', jsonEncode(habits.map((e) => e.toJson()).toList())));
  }
  double get score {
    if (habits.isEmpty) return 0; double s = 0; final t = today();
    for (final h in habits) {
      int el = 0, dn = 0;
      for (int i = 0; i < 30; i++) { final d = back(t, i); if (d.isBefore(h.created)) break; el++; if (h.done.contains(key(d))) dn++; }
      s += el == 0 ? 0 : dn / el;
    }
    return s / habits.length * 100;
  }
}
final store = Store();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.black));
  await store.load();
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false, title: 'TickIt',
    theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: Colors.black, colorScheme: const ColorScheme.dark(primary: gold), splashFactory: NoSplash.splashFactory),
    home: const Root()));
}

class Pressable extends StatefulWidget {
  final Widget child; final VoidCallback? onTap, onLong; final bool buzz;
  const Pressable({super.key, required this.child, this.onTap, this.onLong, this.buzz = true});
  @override State<Pressable> createState() => _PState();
}
class _PState extends State<Pressable> {
  bool d = false;
  @override Widget build(BuildContext c) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => setState(() => d = true),
    onTapUp: (_) => setState(() => d = false),
    onTapCancel: () => setState(() => d = false),
    onTap: () { if (widget.buzz) HapticFeedback.selectionClick(); widget.onTap?.call(); },
    onLongPress: widget.onLong == null ? null : () { HapticFeedback.heavyImpact(); widget.onLong!(); },
    child: AnimatedScale(scale: d ? .91 : 1, duration: const Duration(milliseconds: 90), curve: Curves.easeOut, child: widget.child));
}

Widget roundBtn(IconData i, VoidCallback f, {Color bg = chip, Color fg = Colors.white}) => Pressable(onTap: f,
  child: Container(width: 48, height: 48, decoration: BoxDecoration(color: bg, shape: BoxShape.circle), child: Icon(i, color: fg, size: 24)));

class Root extends StatefulWidget { const Root({super.key}); @override State<Root> createState() => _RootState(); }
class _RootState extends State<Root> {
  int tab = 0;
  Widget nav(IconData i, int t) => Pressable(onTap: () => setState(() => tab = t),
    child: Padding(padding: const EdgeInsets.all(12), child: AnimatedScale(scale: tab == t ? 1.15 : 1, duration: const Duration(milliseconds: 200), child: Icon(i, size: 30, color: tab == t ? gold : const Color(0xFF444444)))));
  @override Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: AnimatedSwitcher(duration: const Duration(milliseconds: 280), child: tab == 0 ? const Home(key: ValueKey(0)) : const Timeline(key: ValueKey(1)))),
    bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(40, 6, 40, 10),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        nav(Icons.dashboard_rounded, 0),
        Pressable(onTap: () => Navigator.push(context, PageRouteBuilder(transitionDuration: const Duration(milliseconds: 340),
          pageBuilder: (_, __, ___) => const AddPage(),
          transitionsBuilder: (_, a, __, child) => SlideTransition(position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child))),
          child: Container(width: 60, height: 52, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.add, color: Colors.black, size: 32))),
        nav(Icons.notes_rounded, 1),
      ]))));
}

class Home extends StatefulWidget { const Home({super.key}); @override State<Home> createState() => _HomeState(); }
class _HomeState extends State<Home> {
  DateTime sel = today(); bool due = false;
  void snack(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s), duration: const Duration(seconds: 1)));
  @override Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: (c, _) {
    final t = today(), k = key(sel);
    final days = List.generate(7, (i) => back(t, 6 - i));
    final all = store.habits, dueL = all.where((h) => !h.done.contains(k)).toList(), list = due ? dueL : all;
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: Text(sel == t ? 'Today, ${ord(sel.day)} ${months[sel.month - 1].substring(0, 3)}' : '${ord(sel.day)} ${months[sel.month - 1]}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700))),
        roundBtn(Icons.workspace_premium, () => snack('Everything is already unlocked'), bg: const Color(0xFF2A2310), fg: const Color(0xFFE8AE3A)),
        const SizedBox(width: 10), roundBtn(Icons.share, () => snack('Share coming soon')),
        const SizedBox(width: 10), roundBtn(Icons.settings, () => showModalBottomSheet(context: context, backgroundColor: card, builder: (_) => SafeArea(child: ListTile(
          leading: const Icon(Icons.delete_outline, color: Colors.redAccent), title: const Text('Delete all data'),
          onTap: () { HapticFeedback.heavyImpact(); store.change(() => store.habits.clear()); Navigator.pop(context); })))),
      ]),
      const SizedBox(height: 22),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: days.map((d) {
        final on = d == sel; final n = all.where((h) => h.done.contains(key(d))).length;
        return Pressable(onTap: () => setState(() => sel = d), child: Column(children: [
          Text(wd[d.weekday - 1], style: TextStyle(color: on ? Colors.white : grey, fontWeight: on ? FontWeight.w700 : FontWeight.w400)),
          const SizedBox(height: 8),
          SizedBox(width: 44, height: 44, child: Stack(alignment: Alignment.center, children: [
            TweenAnimationBuilder<double>(tween: Tween(end: on ? 1 : (all.isEmpty ? 0 : n / all.length)), duration: const Duration(milliseconds: 400), curve: Curves.easeOut,
              builder: (_, v, __) => SizedBox(width: 44, height: 44, child: CircularProgressIndicator(value: v, strokeWidth: on ? 3.5 : 3, color: gold, backgroundColor: const Color(0xFF2A2A2A)))),
            Text('${d.day}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          ])),
        ]));
      }).toList()),
      const SizedBox(height: 22),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.end, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Filter', style: TextStyle(color: grey)), const SizedBox(height: 8),
          Container(decoration: BoxDecoration(color: chip, borderRadius: BorderRadius.circular(16)), child: Row(children: [
            seg('All (${all.length})', !due, () => setState(() => due = false)), seg('Due (${dueL.length})', due, () => setState(() => due = true))])),
        ]),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          const Text('Habit Score', style: TextStyle(color: grey)), const SizedBox(height: 8),
          Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), decoration: BoxDecoration(border: Border.all(color: const Color(0xFF2A2A2A)), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [const Icon(Icons.speed, size: 22), const SizedBox(width: 8),
              TweenAnimationBuilder<double>(tween: Tween(end: store.score), duration: const Duration(milliseconds: 500), builder: (_, v, __) => Text('${v.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)))])),
        ]),
      ]),
      const SizedBox(height: 18),
      Expanded(child: list.isEmpty
        ? Center(child: Text(all.isEmpty ? 'Tap + to add your first habit' : 'All done for this day 🎉', style: const TextStyle(color: grey)))
        : ListView.builder(physics: const BouncingScrollPhysics(), itemCount: list.length, itemBuilder: (_, i) => HabitCard(key: ValueKey(list[i].id), h: list[i], day: sel))),
    ]));
  });
  Widget seg(String s, bool on, VoidCallback f) => Pressable(onTap: f, child: AnimatedContainer(duration: const Duration(milliseconds: 220), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    decoration: BoxDecoration(color: on ? gold : Colors.transparent, borderRadius: BorderRadius.circular(16)), child: Text(s, style: TextStyle(fontSize: 17, color: on ? Colors.black : Colors.white))));
}

class HabitCard extends StatelessWidget {
  final Habit h; final DateTime day;
  const HabitCard({super.key, required this.h, required this.day});
  @override Widget build(BuildContext context) {
    final col = Color(h.color), k = key(day), ok = h.done.contains(k), s = h.streak;
    return Pressable(buzz: false, onLong: () => showDialog(context: context, builder: (_) => AlertDialog(backgroundColor: card, title: Text('Delete "${h.title}"?'), actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(onPressed: () { store.change(() => store.habits.remove(h)); Navigator.pop(context); }, child: const Text('Delete', style: TextStyle(color: Colors.redAccent)))])),
      child: Container(margin: const EdgeInsets.only(bottom: 14), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(26)),
        child: Column(children: [
          Row(children: [
            Container(width: 52, height: 52, decoration: const BoxDecoration(color: chip, shape: BoxShape.circle), child: Icon(icons[h.icon], color: col)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(h.title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600)),
              Text('Streak: $s day${s == 1 ? '' : 's'}', style: const TextStyle(color: grey, fontSize: 17))])),
            Pressable(buzz: false, onTap: () { HapticFeedback.mediumImpact(); store.change(() => ok ? h.done.remove(k) : h.done.add(k)); },
              child: AnimatedContainer(duration: const Duration(milliseconds: 240), width: 56, height: 56,
                decoration: BoxDecoration(shape: BoxShape.circle, color: ok ? col : chip, border: Border.all(color: ok ? col : col.withOpacity(.35), width: 2)),
                child: AnimatedSwitcher(duration: const Duration(milliseconds: 220), transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                  child: Icon(Icons.check, key: ValueKey(ok), size: 30, color: ok ? Colors.black : Colors.white24)))),
          ]),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (_, b) {
            final cols = ((b.maxWidth + 4) / 20).floor(), t = today();
            return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(cols, (ci) => Column(children: List.generate(7, (r) {
              final on = h.done.contains(key(back(t, (cols - 1 - ci) * 7 + r)));
              return AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.only(bottom: 4), width: 16, height: 16,
                decoration: BoxDecoration(color: on ? col : col.withOpacity(.12), borderRadius: BorderRadius.circular(5)));
            }))));
          }),
        ])));
  }
}

class Timeline extends StatelessWidget {
  const Timeline({super.key});
  @override Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: (c, _) {
    final e = <List<Object>>[]; final t = today();
    for (final h in store.habits) {
      if (h.best > 0) e.add([h, 'Unlocked ${h.best} day streak', Icons.emoji_events, h.last ?? t, true]);
      if (h.streak > 0) e.add([h, '${h.streak} day ongoing streak', Icons.local_fire_department, h.last ?? t, true]);
      e.add([h, 'Task Started', Icons.flag, h.created, false]);
    }
    e.sort((a, b) => (b[3] as DateTime).compareTo(a[3] as DateTime));
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 12), Text('Today, ${ord(t.day)} ${months[t.month - 1].substring(0, 3)}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
      const SizedBox(height: 20), Center(child: Text('${months[t.month - 1]} ${t.year}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600))), const SizedBox(height: 16),
      Expanded(child: ListView.builder(physics: const BouncingScrollPhysics(), itemCount: e.length, itemBuilder: (_, i) {
        final h = e[i][0] as Habit, hi = e[i][4] as bool, d = e[i][3] as DateTime;
        return TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: 1), duration: Duration(milliseconds: 300 + i * 60), curve: Curves.easeOut,
          builder: (_, v, child) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 16 * (1 - v)), child: child)),
          child: Padding(padding: const EdgeInsets.only(bottom: 14), child: Row(children: [
            Container(width: 52, height: 52, decoration: BoxDecoration(color: Color(h.color), shape: BoxShape.circle), child: Icon(icons[h.icon], color: Colors.black)),
            const SizedBox(width: 12),
            Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: hi ? const Color(0xFF26220F) : card, borderRadius: BorderRadius.circular(20)),
              child: Row(children: [Icon(e[i][2] as IconData, color: hi ? gold : Colors.white70), const SizedBox(width: 12),
                Expanded(child: Text(e[i][1] as String, style: TextStyle(fontSize: 17, color: hi ? gold : Colors.white))),
                Text('${d.day} ${months[d.month - 1].substring(0, 3)}', style: const TextStyle(color: grey))]))),
          ])));
      })),
    ]));
  });
}

class AddPage extends StatefulWidget { const AddPage({super.key}); @override State<AddPage> createState() => _AddState(); }
class _AddState extends State<AddPage> {
  final tc = TextEditingController(), dc = TextEditingController(); int col = 0, ic = 0; bool quit = false;
  InputDecoration deco(String h) => InputDecoration(hintText: h, filled: true, fillColor: card, contentPadding: const EdgeInsets.all(20),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFF2A2A2A))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: Color(0xFF2A2A2A))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: gold)));
  void save() {
    if (tc.text.trim().isEmpty) { HapticFeedback.heavyImpact(); return; }
    HapticFeedback.mediumImpact();
    store.change(() => store.habits.add(Habit(id: DateTime.now().microsecondsSinceEpoch.toString(), title: tc.text.trim(), desc: dc.text.trim(), color: palette[col], icon: ic, quit: quit)));
    Navigator.pop(context);
  }
  Widget type(String s, bool on, VoidCallback f) => Expanded(child: Pressable(onTap: f, child: AnimatedContainer(duration: const Duration(milliseconds: 220), padding: const EdgeInsets.symmetric(vertical: 16), alignment: Alignment.center,
    decoration: BoxDecoration(color: on ? gold : chip, borderRadius: BorderRadius.circular(14)), child: Text(s, style: TextStyle(fontWeight: FontWeight.w600, color: on ? Colors.black : grey)))));
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor: Colors.black, title: const Text('Add Habit'), actions: [TextButton.icon(onPressed: save, icon: const Icon(Icons.check, color: Colors.white), label: const Text('Save', style: TextStyle(color: Colors.white, fontSize: 17)))]),
    body: ListView(padding: const EdgeInsets.all(16), physics: const BouncingScrollPhysics(), children: [
      TextField(controller: tc, decoration: deco('Enter Habit Title'), textCapitalization: TextCapitalization.sentences), const SizedBox(height: 14),
      TextField(controller: dc, decoration: deco('Enter Description (optional)')), const SizedBox(height: 22),
      const Text('Color', style: TextStyle(color: grey)), const SizedBox(height: 10),
      Wrap(spacing: 14, children: List.generate(palette.length, (i) => Pressable(onTap: () => setState(() => col = i), child: AnimatedContainer(duration: const Duration(milliseconds: 200), width: 42, height: 42,
        decoration: BoxDecoration(color: Color(palette[i]), shape: BoxShape.circle, border: Border.all(color: col == i ? Colors.white : Colors.transparent, width: 3)))))),
      const SizedBox(height: 22), const Text('Icon', style: TextStyle(color: grey)), const SizedBox(height: 10),
      Wrap(spacing: 12, runSpacing: 12, children: List.generate(icons.length, (i) => Pressable(onTap: () => setState(() => ic = i), child: AnimatedContainer(duration: const Duration(milliseconds: 200), width: 52, height: 52,
        decoration: BoxDecoration(color: ic == i ? gold : chip, borderRadius: BorderRadius.circular(16)), child: Icon(icons[i], color: ic == i ? Colors.black : Colors.white))))),
      const SizedBox(height: 22), const Text('Type', style: TextStyle(color: grey)), const SizedBox(height: 10),
      Row(children: [type('Build A Habit', !quit, () => setState(() => quit = false)), const SizedBox(width: 10), type('Quit A Habit', quit, () => setState(() => quit = true))]),
      const SizedBox(height: 8), Center(child: Text(quit ? 'Tap each day you stayed away from it.' : 'Do it regularly. Tap to mark it done.', style: const TextStyle(color: grey))),
    ]));
}
