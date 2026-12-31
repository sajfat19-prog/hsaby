import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'database_helper.dart';
import 'history_page.dart';
import 'order_page.dart';
import 'maswaq_page.dart';
export 'order_page.dart';
export 'maswaq_page.dart';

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

  Widget _button(String t, Widget page) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: SizedBox(
          height: 60,
          child: ElevatedButton(
            onPressed: () => _open(page),
            child: Text(t, style: const TextStyle(fontSize: 22)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حساب الطلبات')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('السعر الصافي: $total دينار',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 30),
          _button('النقدي', const OrderPage(cash: true)),
          _button('الإلكتروني', const OrderPage(cash: false)),
          _button('مسواق', const MaswaqPage()),
          _button('سجل الطلبات', const HistoryPage()),
        ],
      ),
    );
  }
}
