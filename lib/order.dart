class Order {
  final int? id;
  final String type;
  final String? gov;
  final String? size;
  final int price;
  final int delivery;
  final int print;
  final int result;
  final String note;
  final DateTime date;

  Order({
    this.id,
    required this.type,
    this.gov,
    this.size,
    this.price = 0,
    this.delivery = 0,
    this.print = 0,
    required this.result,
    this.note = '',
    required this.date,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type,
        'gov': gov,
        'size': size,
        'price': price,
        'delivery': delivery,
        'print': print,
        'result': result,
        'note': note,
        'date': date.toIso8601String(),
      };

  factory Order.fromMap(Map<String, dynamic> m) => Order(
        id: m['id'] as int?,
        type: m['type'] as String,
        gov: m['gov'] as String?,
        size: m['size'] as String?,
        price: m['price'] as int,
        delivery: m['delivery'] as int,
        print: m['print'] as int,
        result: m['result'] as int,
        note: (m['note'] as String?) ?? '',
        date: DateTime.parse(m['date'] as String),
      );
}
