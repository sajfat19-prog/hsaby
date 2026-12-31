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
    if (mounted) setState(() => total = t);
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
          IconButton(onPressed: _reset, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(
              child: Text('السعر الصافي', style: TextStyle(fontSize: 20))),
          Center(
              child: Text('$total دينار',
                  style: const TextStyle(
                      fontSize: 38, fontWeight: FontWeight.bold))),
          const SizedBox(height: 40),
          _bigButton('النقدي', Colors.green,
              () => _open(const OrderPage(cash: true))),
          const SizedBox(height: 16),
          _bigButton('الإلكتروني', Colors.orange,
              () => _open(const OrderPage(cash: false))),
          const SizedBox(height: 16),
          _bigButton('مسواق', Colors.blue, () => _open(const MaswaqPage())),
          const SizedBox(height: 16),
          _bigButton('سجل الطلبات', Colors.blueGrey,
              () => _open(const HistoryPage())),
        ],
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

class _OrderPageState extends State
