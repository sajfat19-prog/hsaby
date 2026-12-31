import 'package:flutter/material.dart';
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
      title: 'حساب الطلبات',
      locale: const Locale('ar'),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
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
  int total = 0;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final value = await DatabaseHelper.instance.calculateTotal();
    if (!mounted) return;

    setState(() {
      total = value;
      loading = false;
    });
  }

  Future<void> _openOrder(bool cash) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderPage(cash: cash),
      ),
    );
    await _load();
  }

  Future<void> _openMaswaq() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MaswaqPage(),
      ),
    );
    await _load();
  }

  Future<void> _openHistory() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const OrdersHistoryPage(),
      ),
    );
    await _load();
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تصفير الحساب'),
        content: const Text(
          'هل تريد حذف جميع الطلبات والعمليات المحفوظة وتصفير الصافي؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('تصفير وحذف الكل'),
          ),
        ],
      ),
    );

    if (ok != true) return;

    final orders = await DatabaseHelper.instance.getOrders();

    for (final order in orders) {
      await DatabaseHelper.instance.deleteOrder(
        order['id'] as int,
      );
    }

    await _load();
  }

  Widget _bigButton(
    String title,
    Color color,
    VoidCallback onPressed,
  ) {
    return SizedBox(
      width: double.infinity,
      height: 64,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
        ),
        onPressed: onPressed,
        child: Text(
          title,
          style: const TextStyle(fontSize: 24),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('حساب الطلبات'),
        actions: [
          IconButton(
            tooltip: 'سجل الطلبات',
            onPressed: _openHistory,
            icon: const Icon(Icons.receipt_long),
          ),
          IconButton(
            tooltip: 'تصفير الحساب',
            onPressed: _reset,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 10),
            const Text(
              'السعر الصافي',
              style: TextStyle(fontSize: 20),
            ),
            loading
                ? const CircularProgressIndicator()
                : Text(
                    '$total دينار',
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
            const SizedBox(height: 25),

            _bigButton(
              'النقدي',
              Colors.green,
              () => _openOrder(true),
            ),

            const SizedBox(height: 16),

            _bigButton(
              'الإلكتروني',
              Colors.orange,
              () => _openOrder(false),
            ),

            const SizedBox(height: 16),

            _bigButton(
              'مسواق',
              Colors.blue,
              _openMaswaq,
            ),

            const SizedBox(height: 25),

            OutlinedButton.icon(
              onPressed: _openHistory,
              icon: const Icon(Icons.history),
              label: const Text(
                'عرض سجل الطلبات',
                style: TextStyle(fontSize: 19),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// صفحة النقدي والإلكتروني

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

  bool get editing => widget.existing != null;

  @override
  void initState() {
    super.initState();

    if (editing) {
      final order = widget.existing!;

      gov = order['governorate'] as String?;
      priceCtrl.text = '${order['price'] ?? 0}';

      final savedSizes = order['sizes'];

      if (savedSizes is Map) {
        savedSizes.forEach((key, value) {
          qty[key.toString()] = (value as num).toInt();
        });
      }
    }
  }

  int get delivery =>
      gov == null ? 0 : deliveryPrice(gov!);

  int get print {
    int value = 0;

    qty.forEach((key, quantity) {
      value += (sizes[key] ?? 0) * quantity;
    });

    return value;
  }

  int get count {
    int value = 0;

    qty.forEach((key, quantity) {
      value += quantity;
    });

    return value;
  }

  int get price =>
      int.tryParse(priceCtrl.text) ?? 0;

  int get cost => delivery + print;

  int get result =>
      widget.cash ? price - delivery - print : -cost;

  void _add(String size) {
    setState(() {
      qty[size] = (qty[size] ?? 0) + 1;
    });
  }

  void _remove(String size) {
    setState(() {
      final value = (qty[size] ?? 0) - 1;

      if (value <= 0) {
        qty.remove(size);
      } else {
        qty[size] = value;
      }
    });
  }

  Future<void> _save() async {
    if (gov == null || count == 0) return;

    final data = <String, dynamic>{
      'type': widget.cash ? 'نقدي' : 'إلكتروني',
      'governorate': gov,
      'sizes': Map<String, int>.from(qty),
      'delivery': delivery,
      'printCost': print,
      'price': widget.cash ? price : 0,
      'result': result,
    };

    if (editing) {
      await DatabaseHelper.instance.updateOrder(
        widget.existing!['id'] as int,
        data,
      );
    } else {
      await DatabaseHelper.instance.insertOrder(data);
    }

    if (!mounted) return;

    Navigator.pop(context, true);
  }

  @override
  void dispose() {
    priceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          editing
              ? 'تعديل ${widget.cash ? 'النقدي' : 'الإلكتروني'}'
              : widget.cash
                  ? 'النقدي'
                  : 'الإلكتروني',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(
              labelText: 'المحافظة',
              border: OutlineInputBorder(),
            ),
            value: gov,
            items: governorates
                .map(
                  (g) => DropdownMenuItem(
                    value: g,
                    child: Text(g),
                  ),
                )
                .toList(),
            onChanged: (value) {
              setState(() {
                gov = value;
              });
            },
          ),

          const SizedBox(height: 20),

          const Text(
            'القياسات والعدد',
            style: TextStyle(fontSize: 20),
          ),

          const SizedBox(height: 8),

          ...sizes.keys.map(
            (size) => Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$size (${sizes[size]} دينار)',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),

                    IconButton(
                      onPressed:
                          (qty[size] ?? 0) == 0
                              ? null
                              : () => _remove(size),
                      icon: const Icon(
                        Icons.remove_circle_outline,
                      ),
                    ),

                    SizedBox(
                      width: 30,
                      child: Text(
                        '${qty[size] ?? 0}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),

                    IconButton(
                      onPressed: () => _add(size),
                      icon: const Icon(
                        Icons.add_circle_outline,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (widget.cash) ...[
            const SizedBox(height: 16),

            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'سعر الطلب الكلي',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],

          const SizedBox(height: 24),

          Text(
            'التوصيل: $delivery دينار',
            style: const TextStyle(fontSize: 18),
          ),

          if (widget.cash)
            Text(
              'الحساب بعد خصم التوصيل: ${price - delivery} دينار',
              style: const TextStyle(fontSize: 18),
            ),

          Text(
            'خصم مصطفى: $print دينار',
            style: const TextStyle(fontSize: 18),
          ),

          const SizedBox(height: 12),

          Text(
            widget.cash
                ? 'الحساب الصافي: $result دينار'
                : 'يُطرح من الصافي: $cost دينار',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 24),

          SizedBox(
            height: 56,
            child: ElevatedButton(
              onPressed:
                  gov == null ||
                          count == 0 ||
                          (widget.cash && priceCtrl.text.isEmpty)
                      ? null
                      : _save,
              child: Text(
                editing ? 'حفظ التعديل' : 'إضافة الطلب',
                style: const TextStyle(fontSize: 22),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// قسم مسواق

class MaswaqPage extends StatefulWidget {
  final Map<String, dynamic>? existing;

  const MaswaqPage({
    super.key,
    this.existing,
  });

  @override
  State<MaswaqPage> createState() => _MaswaqPageState();
}

class _MaswaqPageState extends State<MaswaqPage> {
  final ctrl = TextEditingController();

  bool addAmount = true;

  bool get editing => widget.existing != null;

  @override
  void initState() {
    super.initState();

    if (editing) {
      final result =
          (widget.existing!['result'] as num).toInt();

      addAmount = result >= 0;
      ctrl.text = result.abs().toString();
    }
  }

  Future<void> _save() async {
    final value = int.tryParse(ctrl.text) ?? 0;

    if (value == 0) return;

    final result = addAmount ? value : -value;

    final data = <String, dynamic>{
      'type': 'مسواق',
      'price': value,
      'result': result,
    };

    if (editing) {
      await DatabaseHelper.instance.updateOrder(
        widget.existing!['id'] as int,
        data,
      );
    } else {
      await DatabaseHelper.instance.insertOrder(data);
    }

    if (!mounted) return;

    Navigator.pop(context, true);
  }

  @override
  void dispose() {
    ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = int.tryParse(ctrl.text) ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('مسواق'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'المبلغ',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),

            const SizedBox(height: 25),

            const Text(
              'اختر نوع العملية',
              style: TextStyle(fontSize: 19),
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      setState(() {
                        addAmount = true;
                      });
                    },
                    child: const Text('جمع'),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      setState(() {
                        addAmount = false;
                      });
                    },
                    child: const Text('طرح'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            Text(
              'قيمة العملية: ${addAmount ? value : -value} دينار',
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 25),

            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: value == 0 ? null : _save,
                child: Text(
                  editing ? 'حفظ التعديل' : 'إضافة',
                  style: const TextStyle(fontSize: 22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// سجل الطلبات

class OrdersHistoryPage extends StatefulWidget {
  const OrdersHistoryPage({super.key});

  @override
  State<OrdersHistoryPage> createState() =>
      _OrdersHistoryPageState();
}

class _OrdersHistoryPageState
    extends State<OrdersHistoryPage> {
  List<Map<String, dynamic>> orders = [];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final data =
        await DatabaseHelper.instance.getOrders();

    if (!mounted) return;

    setState(() {
      orders = data;
      loading = false;
    });
  }

  String _date(dynamic value) {
    if (value == null) return '';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return value.toString();

    final local = date.toLocal();

    return '${local.year}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.day.toString().padLeft(2, '0')} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _edit(
    Map<String, dynamic> order,
  ) async {
    final type = order['type'];

    if (type == 'مسواق') {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MaswaqPage(existing: order),
        ),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderPage(
            cash: type == 'نقدي',
            existing: order,
          ),
        ),
      );
    }

    await _loadOrders();
  }

  Future<void> _delete(int id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حذف الطلب'),
        content: const Text(
          'هل أنت متأكد من حذف هذا الطلب؟',
        ),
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

    if (ok != true) return;

    await DatabaseHelper.instance.deleteOrder(id);

    await _loadOrders();
  }

  Widget _orderCard(
    Map<String, dynamic> order,
  ) {
    final id = order['id'] as int;

    final type = order['type'] ?? '';

    final result =
        (order['result'] as num).toInt();

    final isCash = type == 'نقدي';
    final isElectronic = type == 'إلكتروني';

    final color = isCash
        ? Colors.green
        : isElectronic
            ? Colors.orange
            : Colors.blue;

    final savedSizes = order['sizes'];

    String sizeText = '';

    if (savedSizes is Map && savedSizes.isNotEmpty) {
      sizeText = savedSizes.entries
          .map((e) => '${e.key}: ${e.value}')
          .join('، ');
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'الطلب رقم $id',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text(type),
                  backgroundColor:
                      color.withOpacity(0.15),
                ),
              ],
            ),

            Text(
              'التاريخ: ${_date(order['createdAt'])}',
            ),

            if (order['governorate'] != null)
              Text(
                'المحافظة: ${order['governorate']}',
              ),

            if (sizeText.isNotEmpty)
              Text('القياسات: $sizeText'),

            if (order['delivery'] != null)
              Text(
                'التوصيل: ${order['delivery']} دينار',
              ),

            if (order['printCost'] != null)
              Text(
                'خصم مصطفى: ${order['printCost']} دينار',
              ),

            if (isCash)
              Text(
                'سعر الطلب: ${order['price']} دينار',
              ),

            const Divider(),

            Text(
              'الصافي: $result دينار',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color:
                    result >= 0 ? Colors.green : Colors.red,
              ),
            ),

            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _edit(order),
                    icon: const Icon(Icons.edit),
                    label: const Text('تعديل'),
                  ),
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _delete(id),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('حذف'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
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

  @override
  Widget build(BuildContext context) {
    final total = orders.fold<int>(
      0,
      (sum, order) =>
          sum + (order['result'] as num).toInt(),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل الطلبات'),
        actions: [
          IconButton(
            onPressed: _loadOrders,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : orders.isEmpty
              ? const Center(
                  child: Text(
                    'لا توجد طلبات مسجلة حالياً',
                    style: TextStyle(fontSize: 18),
                  ),
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      child: Column(
                        children: [
                          const Text(
                            'الصافي الكلي',
                            style: TextStyle(fontSize: 18),
                          ),

                          Text(
                            '$total دينار',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          Text(
                            'عدد العمليات: ${orders.length}',
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: orders.length,
                        itemBuilder: (context, index) {
                          return _orderCard(orders[index]);
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}
