import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const TasmeenApp());
}

class TasmeenApp extends StatelessWidget {
  const TasmeenApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تسمين أبو عمر',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.teal,
        useMaterial3: true,
        fontFamily: 'sans-serif',
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: HomeScreen(),
      ),
    );
  }
}

class Batch {
  String id;
  String name; // نوع الحلال / الدفعة
  String pen; // رقم الشبك
  int initialCount; // العدد عند الشراء
  int deadCount; // النافق
  int soldCount; // المباع
  double purchaseTotal; // إجمالي سعر الشراء
  double barleyCost; // تكلفة الشعير
  double alfalfaCost; // تكلفة البرسيم
  double rhodesCost; // تكلفة الرودس
  double medCost; // تكلفة العلاجات
  double otherCost; // مصاريف أخرى
  double salesTotal; // إجمالي المبيعات
  String date;

  Batch({
    required this.id,
    required this.name,
    required this.pen,
    required this.initialCount,
    this.deadCount = 0,
    this.soldCount = 0,
    required this.purchaseTotal,
    this.barleyCost = 0,
    this.alfalfaCost = 0,
    this.rhodesCost = 0,
    this.medCost = 0,
    this.otherCost = 0,
    this.salesTotal = 0,
    required this.date,
  });

  int get remainingCount => initialCount - deadCount - soldCount;
  double get totalExpenses =>
      purchaseTotal + barleyCost + alfalfaCost + rhodesCost + medCost + otherCost;
  double get netProfit => salesTotal - totalExpenses;
  double get costPerHead =>
      (initialCount - deadCount) > 0 ? totalExpenses / (initialCount - deadCount) : 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'pen': pen,
        'initialCount': initialCount,
        'deadCount': deadCount,
        'soldCount': soldCount,
        'purchaseTotal': purchaseTotal,
        'barleyCost': barleyCost,
        'alfalfaCost': alfalfaCost,
        'rhodesCost': rhodesCost,
        'medCost': medCost,
        'otherCost': otherCost,
        'salesTotal': salesTotal,
        'date': date,
      };

  factory Batch.fromJson(Map<String, dynamic> json) => Batch(
        id: json['id'],
        name: json['name'],
        pen: json['pen'] ?? '',
        initialCount: json['initialCount'] ?? 0,
        deadCount: json['deadCount'] ?? 0,
        soldCount: json['soldCount'] ?? 0,
        purchaseTotal: (json['purchaseTotal'] ?? 0).toDouble(),
        barleyCost: (json['barleyCost'] ?? 0).toDouble(),
        alfalfaCost: (json['alfalfaCost'] ?? 0).toDouble(),
        rhodesCost: (json['rhodesCost'] ?? 0).toDouble(),
        medCost: (json['medCost'] ?? 0).toDouble(),
        otherCost: (json['otherCost'] ?? 0).toDouble(),
        salesTotal: (json['salesTotal'] ?? 0).toDouble(),
        date: json['date'] ?? '',
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Batch> batches = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('batches_data');
    if (data != null) {
      final List decoded = jsonDecode(data);
      setState(() {
        batches = decoded.map((e) => Batch.fromJson(e)).toList();
      });
    }
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(batches.map((e) => e.toJson()).toList());
    await prefs.setString('batches_data', encoded);
  }

  void _addBatchDialog() {
    final nameCtrl = TextEditingController();
    final penCtrl = TextEditingController();
    final countCtrl = TextEditingController();
    final priceCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إضافة دفعة شراء جديدة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'النوع (مثلاً: نعيمي، حري)'),
                ),
                TextField(
                  controller: penCtrl,
                  decoration: const InputDecoration(labelText: 'رقم الشبك'),
                ),
                TextField(
                  controller: countCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'عدد الرؤوس'),
                ),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'إجمالي سعر الشراء (ريال)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.isEmpty) return;
                final now = DateTime.now();
                final dateStr = '${now.year}/${now.month}/${now.day}';
                setState(() {
                  batches.insert(
                    0,
                    Batch(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      name: nameCtrl.text,
                      pen: penCtrl.text,
                      initialCount: int.tryParse(countCtrl.text) ?? 0,
                      purchaseTotal: double.tryParse(priceCtrl.text) ?? 0,
                      date: dateStr,
                    ),
                  );
                });
                _saveData();
                Navigator.pop(ctx);
              },
              child: const Text('حفظ الدفعة'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double totalCapital = batches.fold(0, (sum, b) => sum + b.totalExpenses);
    double totalProfit = batches.fold(0, (sum, b) => sum + b.netProfit);
    int totalHeads = batches.fold(0, (sum, b) => sum + b.remainingCount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تسمين أبو عمر', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            color: Colors.teal.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _summaryBox('الموجود', '$totalHeads راس', Colors.teal.shade800),
                _summaryBox('المصروفات', '${totalCapital.toStringAsFixed(0)} ر.س', Colors.orange.shade800),
                _summaryBox('صافي الربح', '${totalProfit.toStringAsFixed(0)} ر.س',
                    totalProfit >= 0 ? Colors.green.shade700 : Colors.red.shade700),
              ],
            ),
          ),
          Expanded(
            child: batches.isEmpty
                ? const Center(
                    child: Text(
                      'لا توجد دفعات مسجلة حالياً\nاضغط على زر (+) بالأسفل لإضافة دفعة',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(10),
                    itemCount: batches.length,
                    itemBuilder: (ctx, i) {
                      final b = batches[i];
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(
                            '${b.name} ${b.pen.isNotEmpty ? "(شبك ${b.pen})" : ""}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                          ),
                          subtitle: Text(
                            'المتبقي: ${b.remainingCount} راس | التكلفة: ${b.totalExpenses.toStringAsFixed(0)} ر.س\n'
                            'تكلفة الراس: ${b.costPerHead.toStringAsFixed(1)} ر.س | الربح: ${b.netProfit.toStringAsFixed(0)} ر.س',
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => Directionality(
                                  textDirection: TextDirection.rtl,
                                  child: BatchDetailScreen(
                                    batch: b,
                                    onUpdate: () {
                                      setState(() {});
                                      _saveData();
                                    },
                                    onDelete: () {
                                      setState(() {
                                        batches.removeAt(i);
                                      });
                                      _saveData();
                                    },
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addBatchDialog,
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('دفعة جديدة'),
      ),
    );
  }

  Widget _summaryBox(String title, String value, Color color) {
    return Column(
      children: [
        Text(title, style: const TextStyle(fontSize: 13, color: Colors.black54)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}

class BatchDetailScreen extends StatefulWidget {
  final Batch batch;
  final VoidCallback onUpdate;
  final VoidCallback onDelete;

  const BatchDetailScreen({
    super.key,
    required this.batch,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<BatchDetailScreen> createState() => _BatchDetailScreenState();
}

class _BatchDetailScreenState extends State<BatchDetailScreen> {
  void _addExpenseDialog(String title, Function(double) onAdd) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('إضافة مبلغ: $title'),
          content: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'المبلغ بالريال'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                final val = double.tryParse(ctrl.text) ?? 0;
                if (val > 0) {
                  setState(() => onAdd(val));
                  widget.onUpdate();
                }
                Navigator.pop(ctx);
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
  }

  void _recordSaleDialog() {
    final countCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تسجيل عملية بيع'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: countCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'عدد الرؤوس المباعة'),
              ),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'إجمالي مبلغ البيع (ريال)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                final c = int.tryParse(countCtrl.text) ?? 0;
                final a = double.tryParse(amountCtrl.text) ?? 0;
                setState(() {
                  widget.batch.soldCount += c;
                  widget.batch.salesTotal += a;
                });
                widget.onUpdate();
                Navigator.pop(ctx);
              },
              child: const Text('حفظ البيع'),
            ),
          ],
        ),
      ),
    );
  }

  void _recordDeadDialog() {
    final countCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تسجيل نافق'),
          content: TextField(
            controller: countCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'عدد الرؤوس النافقة'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () {
                final c = int.tryParse(countCtrl.text) ?? 0;
                setState(() {
                  widget.batch.deadCount += c;
                });
                widget.onUpdate();
                Navigator.pop(ctx);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.batch;
    return Scaffold(
      appBar: AppBar(
        title: Text(b.name),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () {
              widget.onDelete();
              Navigator.pop(context);
            },
          )
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: Colors.teal.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('تاريخ الشراء: ${b.date} | الشبك: ${b.pen}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const Divider(),
                  Text('العدد الأساسي: ${b.initialCount} | المتبقي: ${b.remainingCount} | المباع: ${b.soldCount} | النافق: ${b.deadCount}'),
                  const SizedBox(height: 6),
                  Text('تكلفة الشراء: ${b.purchaseTotal.toStringAsFixed(0)} ر.س'),
                  Text('إجمالي الأعلاف والعلاجات: ${(b.totalExpenses - b.purchaseTotal).toStringAsFixed(0)} ر.س'),
                  Text('التكلفة الكلية: ${b.totalExpenses.toStringAsFixed(0)} ر.س',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('متوسط تكلفة الراس: ${b.costPerHead.toStringAsFixed(1)} ر.س',
                      style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                  const Divider(),
                  Text('إجمالي المبيعات: ${b.salesTotal.toStringAsFixed(0)} ر.س',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('صافي الربح / الخسارة: ${b.netProfit.toStringAsFixed(0)} ر.س',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: b.netProfit >= 0 ? Colors.green.shade800 : Colors.red.shade800,
                      )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('إضافة أعلاف ومصاريف للدفعة:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.grass),
                label: Text('شعير (${b.barleyCost.toStringAsFixed(0)})'),
                onPressed: () => _addExpenseDialog('شعير', (v) => b.barleyCost += v),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.eco),
                label: Text('برسيم (${b.alfalfaCost.toStringAsFixed(0)})'),
                onPressed: () => _addExpenseDialog('برسيم', (v) => b.alfalfaCost += v),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.agriculture),
                label: Text('رودس (${b.rhodesCost.toStringAsFixed(0)})'),
                onPressed: () => _addExpenseDialog('رودس', (v) => b.rhodesCost += v),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.medical_services),
                label: Text('علاجات (${b.medCost.toStringAsFixed(0)})'),
                onPressed: () => _addExpenseDialog('علاجات', (v) => b.medCost += v),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.payments),
                label: Text('مصاريف أخرى (${b.otherCost.toStringAsFixed(0)})'),
                onPressed: () => _addExpenseDialog('مصاريف أخرى', (v) => b.otherCost += v),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('حركة الحلال:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.sell),
                  label: const Text('تسجيل بيع'),
                  onPressed: _recordSaleDialog,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.warning),
                  label: const Text('تسجيل نافق'),
                  onPressed: _recordDeadDialog,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
