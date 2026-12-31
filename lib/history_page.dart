import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'database_helper.dart';
import 'order.dart';
import 'main.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  List<Order> orders = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await DatabaseHelper.instance.all();
    setState(() => orders = list);
  }

  String _typeName(String t) {
    if (t == 'cash') return 'نقدي';
    if (t == 'electronic') return 'إلكتروني';
    return 'مسواق';
  }

  Future<void> _edit(Order o) async {
    if (o.type == 'maswaq') {
      await Navigator.push(context,
          MaterialPageRoute(builder: (_) => MaswaqPage(order: o)));
    } else {
      await Navigator.push(context,
          MaterialPageRoute(builder: (_) => OrderPage(cash: o.type == 'cash', order: o)));
    }
    _load();
  }

  Future<bool> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('حذف هذا الطلب؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('حذف')),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سجل الطلبات')),
      body: orders.isEmpty
          ? const Center(child: Text('ماكو طلبات'))
          : ListView.builder(
              itemCount: orders.length,
              itemBuilder: (c, i) {
                final o = orders[i];
                final date = DateFormat('yyyy/MM/dd  HH:mm').format(o.date);
                final title = o.type == 'maswaq'
                    ? 'مسواق'
                    : '${o.gov ?? ''} - ${o.size ?? ''}';
                return Dismissible(
                  key: ValueKey(o.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.red,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.only(left: 20),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  confirmDismiss: (_) => _confirmDelete(),
                  onDismissed: (_) async {
                    await DatabaseHelper.instance.delete(o.id!);
                    _load();
                  },
                  child: ListTile(
                    title: Text('طلب ${o.id}: $title'),
                    subtitle: Text('${_typeName(o.type)}  |  $date'),
                    trailing: Text('${o.result}',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: o.result >= 0 ? Colors.green : Colors.red)),
                    onTap: () => _edit(o),
                  ),
                );
              },
            ),
    );
  }
}
