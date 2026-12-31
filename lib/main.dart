import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MyApp());

const List<String> governorates = [
  'بغداد', 'البصرة', 'نينوى', 'أربيل', 'السليمانية', 'دهوك',
  'كركوك', 'الأنبار', 'ديالى', 'صلاح الدين', 'بابل', 'كربلاء',
  'النجف', 'القادسية', 'واسط', 'ميسان', 'ذي قار', 'المثنى',
];

const Map<String, int> sizes = {
  '60 في 40': 6500,
  '70 في 50': 7500,
  '90 في 60': 10000,
  '100 في 70': 15000,
  '120 في 80': 18000,
  '140 في 90': 31000,
  '150 في 90': 36000,
};

int deliveryPrice(String gov) {
  if (gov == 'بغداد') return 5000;
  if (gov == 'بابل') return 4000;
  return 6000;
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'حساب الطلبات',
      locale: const Locale('ar'),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int total = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() => total = p.getInt('total') ?? 0);
  }

  Future<void> _change(int delta) async {
    final p = await SharedPreferences.getInstance();
    setState(() => total += delta);
    await p.setInt('total', total);
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تصفير السعر الصافي؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('تصفير')),
        ],
      ),
    );
    if (ok == true) {
      final p = await SharedPreferences.getInstance();
      setState(() => total = 0);
      await p.setInt('total', 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('حساب الطلبات'),
        actions: [
          IconButton(onPressed: _reset, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 10),
            const Text('السعر الصافي', style: TextStyle(fontSize: 20)),
            Text('$total دينار',
                style:
                    const TextStyle(fontSize: 38, fontWeight: FontWeight.bold)),
            const SizedBox(height: 40),
            _bigButton('النقدي', Colors.green, () async {
              final r = await Navigator.push<int>(context,
                  MaterialPageRoute(builder: (_) => const OrderPage(cash: true)));
              if (r != null) _change(r);
            }),
            const SizedBox(height: 16),
            _bigButton('الإلكتروني', Colors.orange, () async {
              final r = await Navigator.push<int>(context,
                  MaterialPageRoute(builder: (_) => const OrderPage(cash: false)));
              if (r != null) _change(r);
            }),
            const SizedBox(height: 16),
            _bigButton('مسواق', Colors.blue, () async {
              final r = await Navigator.push<int>(context,
                  MaterialPageRoute(builder: (_) => const MaswaqPage()));
              if (r != null) _change(r);
            }),
          ],
        ),
      ),
    );
  }

  Widget _bigButton(String t, Color c, VoidCallback f) => SizedBox(
        width: double.infinity,
        height: 64,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: c, foregroundColor: Colors.white),
          onPressed: f,
          child: Text(t, style: const TextStyle(fontSize: 24)),
        ),
      );
}

class OrderPage extends StatefulWidget {
  final bool cash;
  const OrderPage({super.key, required this.cash});
  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  String? gov;
  final Map<String, int> qty = {};
  final priceCtrl = TextEditingController();

  int get delivery => gov == null ? 0 : deliveryPrice(gov!);
  int get print {
    int s = 0;
    qty.forEach((k, v) => s += sizes[k]! * v);
    return s;
  }

  int get count {
    int s = 0;
    qty.forEach((k, v) => s += v);
    return s;
  }

  int get price => int.tryParse(priceCtrl.text) ?? 0;
  int get cost => delivery + print;
  int get result => widget.cash ? price - delivery - print : -cost;

  void _add(String s) => setState(() => qty[s] = (qty[s] ?? 0) + 1);
  void _remove(String s) => setState(() {
        final v = (qty[s] ?? 0) - 1;
        if (v <= 0) {
          qty.remove(s);
        } else {
          qty[s] = v;
        }
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.cash ? 'النقدي' : 'الإلكتروني')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'المحافظة'),
            value: gov,
            items: governorates
                .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                .toList(),
            onChanged: (v) => setState(() => gov = v),
          ),
          const SizedBox(height: 20),
          const Text('القياسات والعدد', style: TextStyle(fontSize: 18)),
          const SizedBox(height: 8),
          ...sizes.keys.map((s) => Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                          child: Text('$s  (${sizes[s]})',
                              style: const TextStyle(fontSize: 17))),
                      IconButton(
                          onPressed: (qty[s] ?? 0) == 0 ? null : () => _remove(s),
                          icon: const Icon(Icons.remove_circle_outline)),
                      SizedBox(
                          width: 30,
                          child: Text('${qty[s] ?? 0}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.bold))),
                      IconButton(
                          onPressed: () => _add(s),
                          icon: const Icon(Icons.add_circle_outline)),
                    ],
                  ),
                ),
              )),
          if (widget.cash) ...[
            const SizedBox(height: 16),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration:
                  const InputDecoration(labelText: 'سعر الطلب الكلي'),
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 24),
          Text('التوصيل: $delivery', style: const TextStyle(fontSize: 18)),
          if (widget.cash)
            Text('الحساب بعد خصم التوصيل: ${price - delivery}',
                style: const TextStyle(fontSize: 18)),
          Text('خصم مصطفى: $print', style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 12),
          Text(
            widget.cash
                ? 'الحساب الصافي: $result'
                : 'يُطرح من الصافي: $cost',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: (gov == null ||
                      count == 0 ||
                      (widget.cash && priceCtrl.text.isEmpty))
                  ? null
                  : () => Navigator.pop(context, result),
              child: const Text('إضافة', style: TextStyle(fontSize: 22)),
            ),
          ),
        ],
      ),
    );
  }
}

class MaswaqPage extends StatefulWidget {
  const MaswaqPage({super.key});
  @override
  State<MaswaqPage> createState() => _MaswaqPageState();
}

class _MaswaqPageState extends State<MaswaqPage> {
  final ctrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final v = int.tryParse(ctrl.text) ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('مسواق')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'المبلغ'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 30),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 60,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white),
                      onPressed:
                          v == 0 ? null : () => Navigator.pop(context, v),
                      child: const Text('جمع', style: TextStyle(fontSize: 22)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SizedBox(
                    height: 60,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white),
                      onPressed:
                          v == 0 ? null : () => Navigator.pop(context, -v),
                      child: const Text('طرح', style: TextStyle(fontSize: 22)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
