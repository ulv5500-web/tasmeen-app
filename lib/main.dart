import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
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

class ExpenseRecord {
  String category;
  double amount;
  String date;

  ExpenseRecord({
    required this.category,
    required this.amount,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'category': category,
        'amount': amount,
        'date': date,
      };

  factory ExpenseRecord.fromJson(Map<String, dynamic> json) => ExpenseRecord(
        category: json['category'] ?? '',
        amount: (json['amount'] ?? 0).toDouble(),
        date: json['date'] ?? '',
      );
}

class SaleRecord {
  int count;
  double unitPrice;
  double totalAmount;
  double profitOrLoss;
  String date;

  SaleRecord({
    required this.count,
    required this.unitPrice,
    required this.totalAmount,
    this.profitOrLoss = 0,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'count': count,
        'unitPrice': unitPrice,
        'totalAmount': totalAmount,
        'profitOrLoss': profitOrLoss,
        'date': date,
      };

  factory SaleRecord.fromJson(Map<String, dynamic> json) => SaleRecord(
        count: json['count'] ?? 0,
        unitPrice: (json['unitPrice'] ?? 0).toDouble(),
        totalAmount: (json['totalAmount'] ?? 0).toDouble(),
        profitOrLoss: (json['profitOrLoss'] ?? 0).toDouble(),
        date: json['date'] ?? '',
      );
}

class Batch {
  String id;
  String name;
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
  String date;
  List<ExpenseRecord> expenseHistory;
  List<SaleRecord> salesHistory;

  Batch({
    required this.id,
    required this.name,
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
    List<ExpenseRecord>? expenseHistory,
    List<SaleRecord>? salesHistory,
  })  : expenseHistory = expenseHistory ?? [],
        salesHistory = salesHistory ?? [];

  int get remainingCount => initialCount - deadCount - soldCount;
  int get aliveAndSoldCount => initialCount - deadCount;
  double get totalFeedAndMed =>
      barleyCost + alfalfaCost + rhodesCost + medCost + otherCost;
  double get totalExpenses => purchaseTotal + totalFeedAndMed;
  double get netProfit => salesTotal - totalExpenses;

  double get actualUnitPurchase => unitPurchasePrice > 0
      ? unitPurchasePrice
      : (initialCount > 0 ? purchaseTotal / initialCount : 0);

  double get feedCostPerHead =>
      aliveAndSoldCount > 0 ? totalFeedAndMed / aliveAndSoldCount : 0;

  double get costPerHead =>
      aliveAndSoldCount > 0 ? totalExpenses / aliveAndSoldCount : 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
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
        'expenseHistory': expenseHistory.map((e) => e.toJson()).toList(),
        'salesHistory': salesHistory.map((e) => e.toJson()).toList(),
      };

  factory Batch.fromJson(Map<String, dynamic> json) => Batch(
        id: json['id'],
        name: json['name'],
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
        expenseHistory: (json['expenseHistory'] as List?)
                ?.map((e) => ExpenseRecord.fromJson(e))
                .toList() ??
            [],
        salesHistory: (json['salesHistory'] as List?)
                ?.map((e) => SaleRecord.fromJson(e))
                .toList() ??
            [],
      );
}

String formatDate(DateTime d) {
  return '${d.year}/${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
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
    final countCtrl = TextEditingController();
    final unitPriceCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();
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
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'تاريخ الشراء',
                          suffixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Text(formatDate(selectedDate)),
                      ),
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
                    setState(() {
                      batches.insert(
                        0,
                        Batch(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          name: nameCtrl.text,
                          initialCount: c,
                          unitPurchasePrice: u,
                          purchaseTotal: c * u,
                          date: formatDate(selectedDate),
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
                            '${b.name} - (${b.date})',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                          ),
                          subtitle: Text(
                            'المتبقي: ${b.remainingCount} راس | أكل الراس: ${b.feedCostPerHead.toStringAsFixed(1)} ر.س\n'
                            'واقف على الراس: ${b.costPerHead.toStringAsFixed(1)} ر.س | الربح: ${b.netProfit.toStringAsFixed(0)} ر.س',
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
    DateTime expenseDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: Text('إضافة مصروف: $title'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: expenseDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2035),
                      );
                      if (picked != null) {
                        setDialogState(() => expenseDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'تاريخ العلف / المصروف',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(formatDate(expenseDate)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: ctrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'المبلغ الإجمالي بالريال'),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                ElevatedButton(
                  onPressed: () {
                    final val = double.tryParse(ctrl.text) ?? 0;
                    if (val > 0) {
                      setState(() {
                        onAdd(val);
                        widget.batch.expenseHistory.insert(
                          0,
                          ExpenseRecord(
                            category: title,
                            amount: val,
                            date: formatDate(expenseDate),
                          ),
                        );
                      });
                      widget.onUpdate();
                    }
                    Navigator.pop(ctx);
                  },
                  child: const Text('إضافة'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _recordSaleDialog() {
    final countCtrl = TextEditingController();
    final unitSaleCtrl = TextEditingController();
    DateTime saleDate = DateTime.now();
    double totalSale = 0;
    double unitCostNow = widget.batch.costPerHead;
    double diffPerHead = 0;
    double totalDiff = 0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          void recalc() {
            final c = int.tryParse(countCtrl.text) ?? 0;
            final u = double.tryParse(unitSaleCtrl.text) ?? 0;
            setDialogState(() {
              totalSale = c * u;
              diffPerHead = u > 0 ? (u - unitCostNow) : 0;
              totalDiff = c * diffPerHead;
            });
          }

          return Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              title: const Text('تسجيل عملية بيع'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'تكلفة الراس الواحد حالياً (شراء + علف):\n${unitCostNow.toStringAsFixed(1)} ريال',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade900),
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: saleDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setDialogState(() => saleDate = picked);
                        }
                      },
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'تاريخ البيع',
                          suffixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Text(formatDate(saleDate)),
                      ),
                    ),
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
                        color: totalDiff >= 0 ? Colors.green.shade50 : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: totalDiff >= 0 ? Colors.green.shade400 : Colors.red.shade400,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'إجمالي البيع: ${totalSale.toStringAsFixed(0)} ريال',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            totalDiff >= 0
                                ? 'ربح الراس: +${diffPerHead.toStringAsFixed(1)} ر.س | إجمالي الربح: +${totalDiff.toStringAsFixed(0)} ر.س'
                                : 'خسارة الراس: ${diffPerHead.toStringAsFixed(1)} ر.س | إجمالي الخسارة: ${totalDiff.toStringAsFixed(0)} ر.س',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: totalDiff >= 0 ? Colors.green.shade900 : Colors.red.shade900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                ElevatedButton(
                  onPressed: () {
                    final c = int.tryParse(countCtrl.text) ?? 0;
                    final u = double.tryParse(unitSaleCtrl.text) ?? 0;
                    final total = c * u;
                    setState(() {
                      widget.batch.soldCount += c;
                      widget.batch.salesTotal += total;
                      widget.batch.salesHistory.insert(
                        0,
                        SaleRecord(
                          count: c,
                          unitPrice: u,
                          totalAmount: total,
                          profitOrLoss: totalDiff,
                          date: formatDate(saleDate),
                        ),
                      );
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
            color: Colors.blue.shade50,
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('حسبة الراس الواحد (رأس المال وقت البيع):',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue.shade900)),
                  const Divider(),
                  Text('1. سعر شراء الراس الواحد: ${b.actualUnitPurchase.toStringAsFixed(1)} ر.س'),
                  Text('2. أكل علف وعلاج الراس الواحد: ${b.feedCostPerHead.toStringAsFixed(1)} ر.س'),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade300),
                    ),
                    child: Text(
                      'الإجمالي الواقف على الراس الواحد: ${b.costPerHead.toStringAsFixed(1)} ر.س',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.blue.shade900),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            color: Colors.teal.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('تاريخ الشراء: ${b.date}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const Divider(),
                  Text('العدد الأساسي: ${b.initialCount} | المتبقي: ${b.remainingCount} | المباع: ${b.soldCount} | النافق: ${b.deadCount}'),
                  const SizedBox(height: 6),
                  Text('إجمالي تكلفة الشراء: ${b.purchaseTotal.toStringAsFixed(0)} ر.س'),
                  Text('إجمالي الأعلاف والعلاجات: ${b.totalFeedAndMed.toStringAsFixed(0)} ر.س'),
                  Text('التكلفة الكلية للدفعة: ${b.totalExpenses.toStringAsFixed(0)} ر.س',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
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
          if (b.expenseHistory.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('سجل الأعلاف والمصاريف:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            ...b.expenseHistory.map((e) => Card(
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.grass, color: Colors.orange),
                    title: Text('${e.category}: ${e.amount.toStringAsFixed(0)} ر.س'),
                    subtitle: Text('تاريخ الإضافة: ${e.date}'),
                  ),
                )),
          ],
          if (b.salesHistory.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('سجل عمليات البيع:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            ...b.salesHistory.map((s) => Card(
                  child: ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.receipt_long,
                      color: s.profitOrLoss >= 0 ? Colors.green : Colors.red,
                    ),
                    title: Text('بيع ${s.count} راس × ${s.unitPrice.toStringAsFixed(0)} ر.س = ${s.totalAmount.toStringAsFixed(0)} ر.س'),
                    subtitle: Text(
                      'تاريخ البيع: ${s.date} | ${s.profitOrLoss >= 0 ? "ربح: +${s.profitOrLoss.toStringAsFixed(0)} ر.س" : "خسارة: ${s.profitOrLoss.toStringAsFixed(0)} ر.س"}',
                    ),
                  ),
                )),
          ],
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
  String periodType = 'شهري';
  int selectedYear = DateTime.now().year;
  int selectedMonth = DateTime.now().month;
  bool isGenerating = false;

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

  Future<Uint8List> _generatePdfBytes(List<Batch> list) async {
    final pdf = pw.Document();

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

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            pw.Center(
              child: pw.Text('Tasmeen Abu Omar - Report',
                  style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(height: 6),
            pw.Center(
              child: pw.Text(
                periodType == 'شهري'
                    ? 'Monthly Report ($selectedMonth/$selectedYear)'
                    : periodType == 'سنوي'
                        ? 'Annual Report ($selectedYear)'
                        : 'Full Summary Report',
                style: const pw.TextStyle(fontSize: 14),
              ),
            ),
            pw.SizedBox(height: 12),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey700),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('Heads -> Bought: $totalInit | Remaining: $totalRem | Sold: $totalSold | Dead: $totalDead'),
                  pw.Text('Purchase: ${totalPurch.toStringAsFixed(0)} SAR | Barley: ${totalBarley.toStringAsFixed(0)} SAR | Alfalfa: ${totalAlfalfa.toStringAsFixed(0)} SAR'),
                  pw.Text('Rhodes: ${totalRhodes.toStringAsFixed(0)} SAR | Medicine: ${totalMed.toStringAsFixed(0)} SAR | Other: ${totalOther.toStringAsFixed(0)} SAR'),
                  pw.Divider(),
                  pw.Text(
                    'Total Expenses: ${totalExp.toStringAsFixed(0)} SAR | Total Sales: ${totalSales.toStringAsFixed(0)} SAR | Net Profit: ${totalProfit.toStringAsFixed(0)} SAR',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 15),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Count', 'Rem', 'Sold', 'Unit Buy', 'Feed/Head', 'Total/Head', 'Sales', 'Profit'],
              data: list.map((b) => [
                b.date,
                '${b.initialCount}',
                '${b.remainingCount}',
                '${b.soldCount}',
                b.actualUnitPurchase.toStringAsFixed(0),
                b.feedCostPerHead.toStringAsFixed(1),
                b.costPerHead.toStringAsFixed(1),
                b.salesTotal.toStringAsFixed(0),
                b.netProfit.toStringAsFixed(0),
              ]).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.teal700),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.center,
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  Future<void> _printReport() async {
    setState(() => isGenerating = true);
    try {
      final bytes = await _generatePdfBytes(filteredBatches);
      await Printing.layoutPdf(name: 'Tasmeen_Report', onLayout: (_) async => bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    } finally {
      if (mounted) setState(() => isGenerating = false);
    }
  }

  Future<void> _exportPdf() async {
    setState(() => isGenerating = true);
    try {
      final bytes = await _generatePdfBytes(filteredBatches);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/Tasmeen_Report.pdf');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([XFile(file.path)], text: reportTitle);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
      }
    } finally {
      if (mounted) setState(() => isGenerating = false);
    }
  }

  Future<void> _exportExcel() async {
    var excel = xl.Excel.createExcel();
    xl.Sheet sheet = excel['التقرير'];
    excel.delete('Sheet1');

    sheet.appendRow([
      xl.TextCellValue('تاريخ الشراء'),
      xl.TextCellValue('النوع'),
      xl.TextCellValue('العدد الأساسي'),
      xl.TextCellValue('المتبقي'),
      xl.TextCellValue('المباع'),
      xl.TextCellValue('النافق'),
      xl.TextCellValue('سعر شراء الراس'),
      xl.TextCellValue('أكل علف الراس'),
      xl.TextCellValue('تكلفة الراس الإجمالية'),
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
        xl.IntCellValue(b.initialCount),
        xl.IntCellValue(b.remainingCount),
        xl.IntCellValue(b.soldCount),
        xl.IntCellValue(b.deadCount),
        xl.DoubleCellValue(b.actualUnitPurchase),
        xl.DoubleCellValue(b.feedCostPerHead),
        xl.DoubleCellValue(b.costPerHead),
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
          if (isGenerating)
            const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
          else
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
