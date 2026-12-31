
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'database_helper.dart';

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
      title: 'حسابي',
      locale: const Locale('ar'),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
      ),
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
  List<Map<String, dynamic>> orders = [];
  int total = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final data = await DatabaseHelper.instance.getOrders();

    if (!mounted) return;

    setState(() {
      orders = data;
      total = data.fold<int>(
        0,
        (sum, order) => sum + (order['result'] as int? ?? 0),
      );
      loading = false;
    });
  }

  Future<void> _saveOrder(Map<String, dynamic> data,
      {int? id, String? oldDate}) async {
    if (id == null) {
      data['createdAt'] = DateTime.now().toIso8601String();
      await DatabaseHelper.instance.insertOrder(data);
    } else {
      data['createdAt'] = oldDate ??
          DateTime.now().toIso8601String();
      await DatabaseHelper.instance.updateOrder(id, data);
    }

    await _loadOrders();
  }

  Future<void> _openOrder({bool cash = true,
      Map<String, dynamic>? existing}) async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => OrderPage(
          cash: cash,
          existing: existing,
        ),
      ),
    );

    if (result != null) {
      await _saveOrder(
        result,
        id: existing?['id'] as int?,
        oldDate: existing?['createdAt'] as String?,
      );
    }
  }

  Future<void> _openMaswaq() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const MaswaqPage()),
    );

    if (result != null) {
      await _saveOrder(result);
    }
  }

  Future<void> _deleteOrder(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حذف الطلب؟'),
        content: const Text('هل أنت متأكد من حذف هذا الطلب؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await DatabaseHelper.instance.deleteOrder(id);
      await _loadOrders();
    }
  }

  String _date(String? value) {
    if (value == null) return '';
    final d = DateTime.tryParse(value)?.toLocal();
    if (d == null) return value;

    String two(int n) => n.toString().padLeft(2, '0');

    return '${d.year}/${two(d.month)}/${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}';
  }

  String _type(String type) {
    switch (type) {
      case 'cash':
        return 'نقدي';
      case 'electronic':
        return 'إلكتروني';
      default:
        return 'مسواق';
    }
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'cash':
        return Colors.green;
      case 'electronic':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('حسابي'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: _loadOrders,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'السعر الصافي',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20),
                ),
                Text(
                  '$total دينار',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 25),

                _bigButton('النقدي', Colors.green,
                    () => _openOrder(cash: true)),
                const SizedBox(height: 12),

                _bigButton('الإلكتروني', Colors.orange,
                    () => _openOrder(cash: false)),
                const SizedBox(height: 12),

                _bigButton('مسواق', Colors.blue, _openMaswaq),

                const SizedBox(height: 30),
                const Divider(),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'سجل الطلبات',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${orders.length} طلب',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (orders.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text('لا توجد طلبات محفوظة حالياً'),
                      ),
                    ),
                  ),

                ...orders.map((order) {
                  final id = order['id'] as int;
                  final type = order['type'] as String? ?? '';
                  final result = order['result'] as int? ?? 0;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'الطلب رقم $id',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(
                                  _type(type),
                                  style: const TextStyle(
                                    color: Colors.white,
                                  ),
                                ),
                                backgroundColor: _typeColor(type),
                              ),
                            ],
                          ),
                          if (order['governorate'] != null)
                            Text('المحافظة: ${order['governorate']}'),
                          Text(
                            'المبلغ: $result دينار',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _date(order['createdAt'] as String?),
                            style: const TextStyle(color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () {
                                  if (type == 'maswaq') {
                                    _editMaswaq(order);
                                  } else {
                                    _openOrder(
                                      cash: type == 'cash',
                                      existing: order,
                                    );
                                  }
                                },
                                icon: const Icon(Icons.edit),
                                label: const Text('تعديل'),
                              ),
                              TextButton.icon(
                                onPressed: () => _deleteOrder(id),
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                label: const Text(
                                  'حذف',
                                  style: TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }

  Future<void> _editMaswaq(Map<String, dynamic> order) async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => MaswaqPage(existing: order),
      ),
    );

    if (result != null) {
      await _saveOrder(
        result,
        id: order['id'] as int,
        oldDate: order['createdAt'] as String?,
      );
    }
  }

  Widget _bigButton(String title, Color color, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 64,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
        ),
        onPressed: onPressed,
        child: Text(title, style: const TextStyle(fontSize: 24)),
      ),
    );
  }
}

class OrderPage extends StatefulWidget {
  final bool cash;
  final Map<String, dynamic>? existing;

  const OrderPage({
    super.key,
    required this.cash,
    this.existing,
  });

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  String? gov;
  final Map<String, int> qty = {};
  final priceCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();

    final old = widget.existing;

    if (old != null) {
      gov = old['governorate'] as String?;

      final savedSizes = old['sizes'] as String?;
      if (savedSizes != null) {
        final decoded = jsonDecode(savedSizes) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          qty[key] = (value as num).toInt();
        });
      }

      priceCtrl.text = '${old['price'] ?? 0}';
    }
  }

  @override
  void dispose() {
    priceCtrl.dispose();
    super.dispose();
  }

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

  int get result =>
      widget.cash ? price - delivery - print : -cost;

  void _add(String s) {
    setState(() => qty[s] = (qty[s] ?? 0) + 1);
  }

  void _remove(String s) {
    setState(() {
      final v = (qty[s] ?? 0) - 1;
      if (v <= 0) {
        qty.remove(s);
      } else {
        qty[s] = v;
      }
    });
  }

  void _save() {
    final data = <String, dynamic>{
      'type': widget.cash ? 'cash' : 'electronic',
      'governorate': gov,
      'sizes': jsonEncode(qty),
      'quantity': count,
      'delivery': delivery,
      'printCost': print,
      'price': widget.cash ? price : 0,
      'result': result,
    };

    Navigator.pop(context, data);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.cash ? 'النقدي' : 'الإلكتروني'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'المحافظة'),
            value: gov,
            items: governorates
                .map((g) => DropdownMenuItem(
                      value: g,
                      child: Text(g),
                    ))
                .toList(),
            onChanged: (v) => setState(() => gov = v),
          ),
          const SizedBox(height: 20),

          const Text(
            'القياسات والعدد',
            style: TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 8),

          ...sizes.keys.map((s) => Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$s  (${sizes[s]})',
                          style: const TextStyle(fontSize: 17),
                        ),
                      ),
                      IconButton(
                        onPressed:
                            (qty[s] ?? 0) == 0 ? null : () => _remove(s),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      SizedBox(
                        width: 30,
                        child: Text(
                          '${qty[s] ?? 0}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _add(s),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ),
              )),

          if (widget.cash) ...[
            const SizedBox(height: 16),
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'سعر الطلب الكلي',
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],

          const SizedBox(height: 24),
          Text('التوصيل: $delivery',
              style: const TextStyle(fontSize: 18)),

          if (widget.cash)
            Text(
              'الحساب بعد خصم التوصيل: ${price - delivery}',
              style: const TextStyle(fontSize: 18),
            ),

          Text(
            'خصم مصطفى: $print',
            style: const TextStyle(fontSize: 18),
          ),

          const SizedBox(height: 12),
          Text(
            widget.cash
                ? 'الحساب الصافي: $result'
                : 'يُطرح من الصافي: $cost',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 24),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed: (gov == null ||
                      count == 0 ||
                      (widget.cash && priceCtrl.text.isEmpty))
                  ? null
                  : _save,
              child: Text(
                widget.existing == null ? 'إضافة' : 'حفظ التعديل',
                style: const TextStyle(fontSize: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MaswaqPage extends StatefulWidget {
  final Map<String, dynamic>? existing;

  const MaswaqPage({super.key, this.existing});

  @override
  State<MaswaqPage> createState() => _MaswaqPageState();
}

class _MaswaqPageState extends State<MaswaqPage> {
  final ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();

    if (widget.existing != null) {
      final result = widget.existing!['result'] as int? ?? 0;
      ctrl.text = result.abs().toString();
    }
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  void _save(int amount) {
    Navigator.pop(context, <String, dynamic>{
      'type': 'maswaq',
      'governorate': null,
      'sizes': '{}',
      'quantity': 0,
      'delivery': 0,
      'printCost': 0,
      'price': amount.abs(),
      'result': amount,
    });
  }

  @override
  Widget build(BuildContext context) {
    final v = int.tryParse(ctrl.text) ?? 0;
    final oldResult =
        widget.existing?['result'] as int? ?? 0;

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
                        foregroundColor: Colors.white,
                      ),
                      onPressed: v == 0
                          ? null
                          : () => _save(v),
                      child: const Text(
                        'جمع',
                        style: TextStyle(fontSize: 22),
                      ),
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
                        foregroundColor: Colors.white,
                      ),
                      onPressed: v == 0
                          ? null
                          : () => _save(-v),
                      child: const Text(
                        'طرح',
                        style: TextStyle(fontSize: 22),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (widget.existing != null) ...[
              const SizedBox(height: 12),
              Text('القيمة السابقة: $oldResult دينار'),
            ],
          ],
        ),
      ),
    );
  }
}
