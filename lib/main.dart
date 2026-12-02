import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:printing/printing.dart';
import 'package:excel/excel.dart' as xl;
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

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
  String name;
  String pen;
  int initialCount;
  int deadCount;
  int soldCount;
  double unitPurchasePrice;
  double purchaseTotal;
  double barleyCost;
  double alfalfaCost;
  double rhodesCost;
  double medCost;
  double otherCost;
  double salesTotal;
  String date; // YYYY/MM/DD

  Batch({
    required this.id,
    required this.name,
    required this.pen,
    required this.initialCount,
    this.deadCount = 0,
    this.soldCount = 0,
    this.unitPurchasePrice = 0,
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
  double get totalFeedAndMed =>
      barleyCost + alfalfaCost + rhodesCost + medCost + otherCost;
  double get totalExpenses => purchaseTotal + totalFeedAndMed;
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
        'unitPurchasePrice': unitPurchasePrice,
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
        unitPurchasePrice: (json['unitPurchasePrice'] ?? 0).toDouble(),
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
    final unitPriceCtrl = TextEditingController();
    double calculatedTotal = 0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          void recalc() {
            final c = int.tryParse(countCtrl.text) ?? 0;
            final u = double.tryParse(unitPriceCtrl.text) ?? 0;
            setDialogState(() {
              calculatedTotal = c * u;
            });
          }

          return Directionality(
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
                      onChanged: (_) => recalc(),
                      decoration: const InputDecoration(labelText: 'عدد الرؤوس'),
                    ),
                    TextField(
                      controller: unitPriceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => recalc(),
                      decoration: const InputDecoration(labelText: 'سعر الراس الواحد (ريال)'),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.teal.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.teal.shade300),
                      ),
                      child: Text(
                        'السعر الإجمالي لجميع الرؤوس:\n${calculatedTotal.toStringAsFixed(0)} ريال',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.teal.shade900,
                        ),
                      ),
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
                    final c = int.tryParse(countCtrl.text) ?? 0;
                    final u = double.tryParse(unitPriceCtrl.text) ?? 0;
                    final now = DateTime.now();
                    final dateStr =
                        '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';
                    setState(() {
                      batches.insert(
                        0,
                        Batch(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          name: nameCtrl.text,
                          pen: penCtrl.text,
                          initialCount: c,
                          unitPurchasePrice: u,
                          purchaseTotal: c * u,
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
          );
        },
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
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.bar_chart, color: Colors.white),
            label: const Text('التقارير', style: TextStyle(fontWeight: FontWeight.bold)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => Directionality(
                    textDirection: TextDirection.rtl,
                    child: ReportsScreen(batches: batches),
                  ),
                ),
              );
            },
          ),
        ],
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
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
    final unitSaleCtrl = TextEditingController();
    double totalSale = 0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          void recalc() {
            final c = int.tryParse(countCtrl.text) ?? 0;
            final u = double.tryParse(unitSaleCtrl.text) ?? 0;
            setDialogState(() {
              totalSale = c * u;
            });
          }

          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Text('تسجيل عملية بيع'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: countCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => recalc(),
                    decoration: const InputDecoration(labelText: 'عدد الرؤوس المباعة'),
                  ),
                  TextField(
                    controller: unitSaleCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => recalc(),
                    decoration: const InputDecoration(labelText: 'سعر بيع الراس الواحد (ريال)'),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'إجمالي البيع: ${totalSale.toStringAsFixed(0)} ريال',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.green.shade900,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                ElevatedButton(
                  onPressed: () {
                    final c = int.tryParse(countCtrl.text) ?? 0;
                    final u = double.tryParse(unitSaleCtrl.text) ?? 0;
                    setState(() {
                      widget.batch.soldCount += c;
                      widget.batch.salesTotal += (c * u);
                    });
                    widget.onUpdate();
                    Navigator.pop(ctx);
                  },
                  child: const Text('حفظ البيع'),
                ),
              ],
            ),
          );
        },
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
                  if (b.unitPurchasePrice > 0)
                    Text('سعر شراء الراس الواحد: ${b.unitPurchasePrice.toStringAsFixed(1)} ر.س'),
                  Text('إجمالي تكلفة الشراء: ${b.purchaseTotal.toStringAsFixed(0)} ر.س'),
                  Text('إجمالي الأعلاف والعلاجات: ${b.totalFeedAndMed.toStringAsFixed(0)} ر.س'),
                  Text('التكلفة الكلية: ${b.totalExpenses.toStringAsFixed(0)} ر.س',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('متوسط تكلفة الراس شامل العلف: ${b.costPerHead.toStringAsFixed(1)} ر.س',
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

class ReportsScreen extends StatefulWidget {
  final List<Batch> batches;
  const ReportsScreen({super.key, required this.batches});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String periodType = 'شهري'; // شهري أو سنوي أو الكل
  int selectedYear = DateTime.now().year;
  int selectedMonth = DateTime.now().month;

  List<Batch> get filteredBatches {
    return widget.batches.where((b) {
      if (periodType == 'الكل') return true;
      final parts = b.date.split('/');
      if (parts.length < 2) return true;
      final y = int.tryParse(parts[0]) ?? selectedYear;
      final m = int.tryParse(parts[1]) ?? selectedMonth;
      if (periodType == 'سنوي') {
        return y == selectedYear;
      } else {
        return y == selectedYear && m == selectedMonth;
      }
    }).toList();
  }

  String get reportTitle {
    if (periodType == 'شهري') {
      return 'التقرير الشهري ($selectedMonth / $selectedYear)';
    } else if (periodType == 'سنوي') {
      return 'التقرير السنوي لعام ($selectedYear)';
    }
    return 'التقرير العام الشامل';
  }

  String _buildHtmlReport(List<Batch> list) {
    int totalInit = list.fold(0, (s, b) => s + b.initialCount);
    int totalRem = list.fold(0, (s, b) => s + b.remainingCount);
    int totalSold = list.fold(0, (s, b) => s + b.soldCount);
    int totalDead = list.fold(0, (s, b) => s + b.deadCount);
    double totalPurch = list.fold(0, (s, b) => s + b.purchaseTotal);
    double totalBarley = list.fold(0, (s, b) => s + b.barleyCost);
    double totalAlfalfa = list.fold(0, (s, b) => s + b.alfalfaCost);
    double totalRhodes = list.fold(0, (s, b) => s + b.rhodesCost);
    double totalMed = list.fold(0, (s, b) => s + b.medCost);
    double totalOther = list.fold(0, (s, b) => s + b.otherCost);
    double totalExp = list.fold(0, (s, b) => s + b.totalExpenses);
    double totalSales = list.fold(0, (s, b) => s + b.salesTotal);
    double totalProfit = list.fold(0, (s, b) => s + b.netProfit);

    String rows = list.map((b) => '''
      <tr>
        <td>${b.date}</td>
        <td>${b.name} (${b.pen})</td>
        <td>${b.initialCount}</td>
        <td>${b.remainingCount}</td>
        <td>${b.soldCount}</td>
        <td>${b.deadCount}</td>
        <td>${b.purchaseTotal.toStringAsFixed(0)}</td>
        <td>${b.totalFeedAndMed.toStringAsFixed(0)}</td>
        <td>${b.salesTotal.toStringAsFixed(0)}</td>
        <td>${b.netProfit.toStringAsFixed(0)}</td>
      </tr>
    ''').join('');

    return '''
    <!DOCTYPE html>
    <html dir="rtl" lang="ar">
    <head>
      <meta charset="UTF-8">
      <style>
        body { font-family: Tahoma, Arial, sans-serif; direction: rtl; padding: 20px; }
        h1 { color: #00695c; text-align: center; }
        h2 { color: #333; text-align: center; font-size: 18px; }
        table { width: 100%; border-collapse: collapse; margin-top: 15px; font-size: 13px; }
        th, td { border: 1px solid #999; padding: 8px; text-align: center; }
        th { background-color: #00695c; color: white; }
        .summary { margin-top: 20px; background: #f1f8f7; padding: 12px; border: 1px solid #00695c; }
      </style>
    </head>
    <body>
      <h1>مشروع تسمين أبو عمر</h1>
      <h2>$reportTitle</h2>
      <div class="summary">
        <p><strong>إجمالي الرؤوس المشتراة:</strong> $totalInit | <strong>المتبقي:</strong> $totalRem | <strong>المباع:</strong> $totalSold | <strong>النافق:</strong> $totalDead</p>
        <p><strong>تكلفة الشراء:</strong> ${totalPurch.toStringAsFixed(0)} ر.س | <strong>الشعير:</strong> ${totalBarley.toStringAsFixed(0)} ر.س | <strong>البرسيم:</strong> ${totalAlfalfa.toStringAsFixed(0)} ر.س | <strong>الرودس:</strong> ${totalRhodes.toStringAsFixed(0)} ر.س</p>
        <p><strong>العلاجات:</strong> ${totalMed.toStringAsFixed(0)} ر.س | <strong>مصاريف أخرى:</strong> ${totalOther.toStringAsFixed(0)} ر.س</p>
        <p><strong>إجمالي المصروفات:</strong> ${totalExp.toStringAsFixed(0)} ر.س | <strong>إجمالي المبيعات:</strong> ${totalSales.toStringAsFixed(0)} ر.س | <strong>صافي الربح:</strong> ${totalProfit.toStringAsFixed(0)} ر.س</p>
      </div>
      <table>
        <thead>
          <tr>
            <th>التاريخ</th>
            <th>الدفعة</th>
            <th>العدد</th>
            <th>المتبقي</th>
            <th>المباع</th>
            <th>النافق</th>
            <th>الشراء</th>
            <th>الأعلاف والعلاج</th>
            <th>المبيعات</th>
            <th>الربح</th>
          </tr>
        </thead>
        <tbody>
          $rows
        </tbody>
      </table>
    </body>
    </html>
    ''';
  }

  Future<void> _printReport() async {
    final html = _buildHtmlReport(filteredBatches);
    await Printing.layoutPdf(
      name: reportTitle,
      onLayout: (format) async => await Printing.convertHtml(format: format, html: html),
    );
  }

  Future<void> _exportPdf() async {
    final html = _buildHtmlReport(filteredBatches);
    final bytes = await Printing.convertHtml(html: html);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/تقرير_تسمين_ابو_عمر.pdf');
    await file.writeAsBytes(bytes);
    await Share.shareXFiles([XFile(file.path)], text: reportTitle);
  }

  Future<void> _exportExcel() async {
    var excel = xl.Excel.createExcel();
    xl.Sheet sheet = excel['التقرير'];
    excel.delete('Sheet1');

    sheet.appendRow([
      xl.TextCellValue('التاريخ'),
      xl.TextCellValue('النوع'),
      xl.TextCellValue('الشبك'),
      xl.TextCellValue('العدد الأساسي'),
      xl.TextCellValue('المتبقي'),
      xl.TextCellValue('المباع'),
      xl.TextCellValue('النافق'),
      xl.TextCellValue('سعر الراس'),
      xl.TextCellValue('إجمالي الشراء'),
      xl.TextCellValue('الشعير'),
      xl.TextCellValue('البرسيم'),
      xl.TextCellValue('الرودس'),
      xl.TextCellValue('العلاجات'),
      xl.TextCellValue('مصاريف أخرى'),
      xl.TextCellValue('إجمالي التكلفة'),
      xl.TextCellValue('إجمالي المبيعات'),
      xl.TextCellValue('صافي الربح'),
    ]);

    for (var b in filteredBatches) {
      sheet.appendRow([
        xl.TextCellValue(b.date),
        xl.TextCellValue(b.name),
        xl.TextCellValue(b.pen),
        xl.IntCellValue(b.initialCount),
        xl.IntCellValue(b.remainingCount),
        xl.IntCellValue(b.soldCount),
        xl.IntCellValue(b.deadCount),
        xl.DoubleCellValue(b.unitPurchasePrice),
        xl.DoubleCellValue(b.purchaseTotal),
        xl.DoubleCellValue(b.barleyCost),
        xl.DoubleCellValue(b.alfalfaCost),
        xl.DoubleCellValue(b.rhodesCost),
        xl.DoubleCellValue(b.medCost),
        xl.DoubleCellValue(b.otherCost),
        xl.DoubleCellValue(b.totalExpenses),
        xl.DoubleCellValue(b.salesTotal),
        xl.DoubleCellValue(b.netProfit),
      ]);
    }

    final fileBytes = excel.save();
    if (fileBytes != null) {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/تقرير_تسمين_ابو_عمر.xlsx');
      await file.writeAsBytes(fileBytes);
      await Share.shareXFiles([XFile(file.path)], text: reportTitle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = filteredBatches;
    int totalInit = list.fold(0, (s, b) => s + b.initialCount);
    int totalRem = list.fold(0, (s, b) => s + b.remainingCount);
    int totalSold = list.fold(0, (s, b) => s + b.soldCount);
    int totalDead = list.fold(0, (s, b) => s + b.deadCount);
    double totalPurch = list.fold(0, (s, b) => s + b.purchaseTotal);
    double totalBarley = list.fold(0, (s, b) => s + b.barleyCost);
    double totalAlfalfa = list.fold(0, (s, b) => s + b.alfalfaCost);
    double totalRhodes = list.fold(0, (s, b) => s + b.rhodesCost);
    double totalMed = list.fold(0, (s, b) => s + b.medCost);
    double totalOther = list.fold(0, (s, b) => s + b.otherCost);
    double totalExp = list.fold(0, (s, b) => s + b.totalExpenses);
    double totalSales = list.fold(0, (s, b) => s + b.salesTotal);
    double totalProfit = list.fold(0, (s, b) => s + b.netProfit);

    return Scaffold(
      appBar: AppBar(
        title: const Text('التقارير والطباعة'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: periodType,
                  decoration: const InputDecoration(labelText: 'نوع التقرير', border: OutlineInputBorder()),
                  items: ['شهري', 'سنوي', 'الكل']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setState(() => periodType = v!),
                ),
              ),
              if (periodType != 'الكل') ...[
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: selectedYear,
                    decoration: const InputDecoration(labelText: 'السنة', border: OutlineInputBorder()),
                    items: [2025, 2026, 2027, 2028]
                        .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                        .toList(),
                    onChanged: (v) => setState(() => selectedYear = v!),
                  ),
                ),
              ],
              if (periodType == 'شهري') ...[
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: selectedMonth,
                    decoration: const InputDecoration(labelText: 'الشهر', border: OutlineInputBorder()),
                    items: List.generate(12, (i) => i + 1)
                        .map((m) => DropdownMenuItem(value: m, child: Text('شهر $m')))
                        .toList(),
                    onChanged: (v) => setState(() => selectedMonth = v!),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Card(
            color: Colors.teal.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(reportTitle,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal.shade900)),
                  const Divider(),
                  Text('عدد الدفعات: ${list.length}'),
                  Text('المشترى: $totalInit راس | المتبقي: $totalRem | المباع: $totalSold | النافق: $totalDead'),
                  const Divider(),
                  Text('إجمالي شراء الحلال: ${totalPurch.toStringAsFixed(0)} ر.س'),
                  Text('مصروف الشعير: ${totalBarley.toStringAsFixed(0)} ر.س'),
                  Text('مصروف البرسيم: ${totalAlfalfa.toStringAsFixed(0)} ر.س'),
                  Text('مصروف الرودس: ${totalRhodes.toStringAsFixed(0)} ر.س'),
                  Text('مصروف العلاجات: ${totalMed.toStringAsFixed(0)} ر.س'),
                  Text('مصاريف أخرى: ${totalOther.toStringAsFixed(0)} ر.س'),
                  const Divider(),
                  Text('إجمالي المصروفات الكلية: ${totalExp.toStringAsFixed(0)} ر.س',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('إجمالي المبيعات: ${totalSales.toStringAsFixed(0)} ر.س',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text('صافي الربح / الخسارة: ${totalProfit.toStringAsFixed(0)} ر.س',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: totalProfit >= 0 ? Colors.green.shade800 : Colors.red.shade800,
                      )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueGrey.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.print),
                  label: const Text('طباعة'),
                  onPressed: _printReport,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('PDF'),
                  onPressed: _exportPdf,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.table_view),
                  label: const Text('Excel'),
                  onPressed: _exportExcel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
