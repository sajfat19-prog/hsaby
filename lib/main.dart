import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'database_helper.dart';
import 'history_page.dart';
import 'order.dart';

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

int? parseAmount(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(ar[i], '$i');
  }
  return int.tryParse(s.replaceAll(',', '').trim());
}

String fmtDate(DateTime d) => DateFormat('yyyy/MM/dd  HH:mm').format(d);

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
    final t = await DatabaseHelper.instance.total();
    setState(() => total = t);
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _load();
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حذف كل الطلبات وتصفير الصافي؟'),
        content: const Text('هذا يحذف السجل كله ولا يمكن التراجع.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('حذف الكل')),
        ],
      ),
    );
    if (ok == true) {
      final all = await DatabaseHelper.instance.all();
      for (final o in all) {
        await DatabaseHelper.instance.delete(o.id!);
      }
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('حساب الطلبات'),
        actions: [
          IconButton(
              onPressed: () => _open(const HistoryPage()),
              icon: const Icon(Icons.history)),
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
            _bigButton('النقدي', Colors.green,
                () => _open(const OrderPage(cash: true))),
            const SizedBox(height: 16),
            _bigButton('الإلكتروني', Colors.orange,
                () => _open(const OrderPage(cash: false))),
            const SizedBox(height: 16),
            _bigButton('مسواق', Colors.blue, () => _open(const MaswaqPage())),
            const SizedBox(height: 16),
            _bigButton('سجل الطلبات', Colors.grey.shade700,
                () => _open(const HistoryPage())),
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
  final Order? order;
  const OrderPage({super.key, required this.cash, this.order});
  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  String? gov;
  String? size;
  late DateTime date;
  final priceCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final o = widget.order;
    if (o != null) {
      gov = o.gov;
      size = o.size;
      date = o.date;
      noteCtrl.text = o.note;
      if (widget.cash) priceCtrl.text = '${o.price}';
    } else {
      date = DateTime.now();
    }
  }

  int get delivery => gov == null ? 0 : deliveryPrice(gov!);
  int get print => size == null ? 0 : sizes[size]!;
  int get price => parseAmount(priceCtrl.text) ?? 0;
  int get cost => delivery + print;
  int get result => widget.cash ? price - delivery - print : -cost;

  Future<void> _save() async {
    final o = Order(
      id: widget.order?.id,
      type: widget.cash ? 'cash' : 'electronic',
      gov: gov,
      size: size,
      price: widget.cash ? price : 0,
      delivery: delivery,
      print: print,
      result: result,
      note: noteCtrl.text,
      date: date,
    );
    if (widget.order == null) {
      await DatabaseHelper.instance.insert(o);
    } else {
      await DatabaseHelper.instance.update(o);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.order != null;
    final canSave = gov != null &&
        size != null &&
        (!widget.cash || parseAmount(priceCtrl.text) != null);
    return Scaffold(
      appBar: AppBar(title: Text(widget.cash ? 'النقدي' : 'الإلكتروني')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('تاريخ الطلب: ${fmtDate(date)}',
              style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'المحافظة'),
            value: gov,
            items: governorates
                .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                .toList(),
            onChanged: (v) => setState(() => gov = v),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'القياس'),
            value: size,
            items: sizes.keys
                .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (v) => setState(() => size = v),
          ),
          if (widget.cash) ...[
            const SizedBox(height: 16),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'سعر اللوحة'),
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: noteCtrl,
            decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)'),
          ),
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
              onPressed: canSave ? _save : null,
              child: Text(editing ? 'حفظ التعديل' : 'إضافة',
                  style: const TextStyle(fontSize: 22)),
            ),
          ),
        ],
      ),
    );
  }
}

class MaswaqPage extends StatefulWidget {
  final Order? order;
  const MaswaqPage({super.key, this.order});
  @override
  State<MaswaqPage> createState() => _MaswaqPageState();
}

class _MaswaqPageState extends State<MaswaqPage> {
  final ctrl = TextEditingController();
  final noteCtrl = TextEditingController();
  late DateTime date;

  @override
  void initState() {
    super.initState();
    final o = widget.order;
    if (o != null) {
      ctrl.text = '${o.result.abs()}';
      noteCtrl.text = o.note;
      date = o.date;
    } else {
      date = DateTime.now();
    }
  }

  Future<void> _save(int amount) async {
    final o = Order(
      id: widget.order?.id,
      type: 'maswaq',
      result: amount,
      note: noteCtrl.text,
      date: date,
    );
    if (widget.order == null) {
      await DatabaseHelper.instance.insert(o);
    } else {
      await DatabaseHelper.instance.update(o);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final v = parseAmount(ctrl.text) ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('مسواق')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text('التاريخ: ${fmtDate(date)}',
                style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'المبلغ'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)'),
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
                      onPressed: v == 0 ? null : () => _save(v),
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
                      onPressed: v == 0 ? null : () => _save(-v),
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
