import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'order.dart';
import 'main.dart';

class OrderPage extends StatefulWidget {
  final bool cash;
  final Order? order;
  const OrderPage({super.key, required this.cash, this.order});
  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  String? gov;
  late DateTime date;
  final Map<String, int> qty = {};
  final priceCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final o = widget.order;
    date = o?.date ?? DateTime.now();
    if (o == null) return;
    gov = o.gov;
    noteCtrl.text = o.note;
    if (widget.cash) priceCtrl.text = '${o.price}';
    for (final part in (o.size ?? '').split('، ')) {
      final p = part.split(' × ');
      if (sizes.containsKey(p[0])) {
        qty[p[0]] = p.length > 1 ? int.parse(p[1]) : 1;
      }
    }
  }

  int get delivery => gov == null ? 0 : deliveryPrice(gov!);
  int get discount =>
      qty.entries.fold(0, (s, e) => s + sizes[e.key]! * e.value);
  int get boards => qty.values.fold(0, (a, b) => a + b);
  int get price => parseAmount(priceCtrl.text) ?? 0;
  int get cost => delivery + discount;
  int get result => widget.cash ? price - cost : -cost;

  void _count(String s, int d) {
    setState(() {
      final n = (qty[s] ?? 0) + d;
      if (n <= 0) {
        qty.remove(s);
      } else {
        qty[s] = n;
      }
    });
  }

  Future<void> _save() async {
    final o = Order(
      id: widget.order?.id,
      type: widget.cash ? 'cash' : 'electronic',
      gov: gov,
      size: qty.entries.map((e) => '${e.key} × ${e.value}').join('، '),
      price: widget.cash ? price : 0,
      delivery: delivery,
      print: discount,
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
    final canSave = gov != null &&
        boards > 0 &&
        (!widget.cash || parseAmount(priceCtrl.text) != null);
    return Scaffold(
      appBar: AppBar(title: Text(widget.cash ? 'النقدي' : 'الإلكتروني')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('تاريخ الطلب: ${fmtDate(date)}'),
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'المحافظة'),
            value: gov,
            items: governorates
                .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                .toList(),
            onChanged: (v) => setState(() => gov = v),
          ),
          const SizedBox(height: 16),
          for (final s in sizes.keys)
            Row(
              children: [
                Expanded(child: Text(s, style: const TextStyle(fontSize: 18))),
                IconButton(
                    onPressed: () => _count(s, -1),
                    icon: const Icon(Icons.remove_circle_outline)),
                Text('${qty[s] ?? 0}', style: const TextStyle(fontSize: 20)),
                IconButton(
                    onPressed: () => _count(s, 1),
                    icon: const Icon(Icons.add_circle_outline)),
              ],
            ),
          if (widget.cash)
            TextField(
              controller: priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'سعر الطلب الكلي'),
              onChanged: (_) => setState(() {}),
            ),
          TextField(
            controller: noteCtrl,
            decoration: const InputDecoration(labelText: 'ملاحظة (اختياري)'),
          ),
          const SizedBox(height: 16),
          Text('عدد اللوحات: $boards'),
          Text('عدد القياسات: ${qty.length}'),
          Text('التوصيل: $delivery'),
          Text('خصم مصطفى: $discount'),
          Text(
            widget.cash ? 'الحساب الصافي: $result' : 'يُطرح من الصافي: $cost',
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: canSave ? _save : null,
            child: Text(widget.order != null ? 'حفظ التعديل' : 'إضافة'),
          ),
        ],
      ),
    );
  }
}
