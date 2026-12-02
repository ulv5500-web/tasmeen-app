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
            
