import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'order.dart';
import 'main.dart';

class MaswaqPage extends StatefulWidget {
  final Order? order;
  const MaswaqPage({super.key, this.order});
  @override
  State<MaswaqPage> createState() => _MaswaqPageState();
}

class _MaswaqPageState extends State<MaswaqPage> {
  final ctrl = TextEditingController();
  late DateTime date;

  @override
  void initState() {
    super.initState();
    final o = widget.order;
    date = o?.date ?? DateTime.now();
    if (o != null) ctrl.text = '${o.result.abs()}';
  }

  Future<void> _save(int amount) async {
    final o = Order(
        id: widget.order?.id, type: 'maswaq', result: amount, date: date);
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
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('التاريخ: ${fmtDate(date)}'),
          TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'المبلغ'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
              onPressed: v == 0 ? null : () => _save(v),
              child: const Text('جمع')),
          const SizedBox(height: 12),
          ElevatedButton(
              onPressed: v == 0 ? null : () => _save(-v),
              child: const Text('طرح')),
        ],
      ),
    );
  }
}
