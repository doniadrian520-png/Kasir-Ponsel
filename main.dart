import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KasirDoniPonselApp());
}

class KasirDoniPonselApp extends StatelessWidget {
  const KasirDoniPonselApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kasir Doni Ponsel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
          primary: const Color(0xFF2563EB),
          surface: const Color(0xFFF4F7FC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7FC),
        fontFamily: 'Roboto',
      ),
      home: const MainShell(),
    );
  }
}

// ==========================================
// DATA MODELS
// ==========================================

class Product {
  String id;
  String name;
  String category;
  String operatorTag;
  int cost;
  int price;
  String status; // 'aktif' or 'gangguan'
  String? note;
  String? imagePath;

  Product({
    required this.id,
    required this.name,
    required this.category,
    this.operatorTag = '',
    required this.cost,
    required this.price,
    this.status = 'aktif',
    this.note,
    this.imagePath,
  });

  int get profit => price - cost;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'operatorTag': operatorTag,
        'cost': cost,
        'price': price,
        'status': status,
        'note': note,
        'imagePath': imagePath,
      };

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: json['id'] ?? '',
        name: json['name'] ?? '',
        category: json['category'] ?? 'Pulsa',
        operatorTag: json['operatorTag'] ?? '',
        cost: (json['cost'] ?? 0) as int,
        price: (json['price'] ?? 0) as int,
        status: json['status'] ?? 'aktif',
        note: json['note'],
        imagePath: json['imagePath'],
      );
}

class CartItem {
  final Product product;
  int qty;
  String targetNumber;

  CartItem({
    required this.product,
    this.qty = 1,
    this.targetNumber = '',
  });
}

class SaleRecord {
  String id;
  DateTime date;
  String customerName;
  String waNumber;
  String paymentMethod; // Tunai, QRIS, Transfer, Kasbon
  int subtotal;
  int adminFee;
  int discount;
  int total;
  int profit;
  List<Map<String, dynamic>> items;

  SaleRecord({
    required this.id,
    required this.date,
    this.customerName = '',
    this.waNumber = '',
    required this.paymentMethod,
    required this.subtotal,
    this.adminFee = 0,
    this.discount = 0,
    required this.total,
    required this.profit,
    required this.items,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'customerName': customerName,
        'waNumber': waNumber,
        'paymentMethod': paymentMethod,
        'subtotal': subtotal,
        'adminFee': adminFee,
        'discount': discount,
        'total': total,
        'profit': profit,
        'items': items,
      };

  factory SaleRecord.fromJson(Map<String, dynamic> json) => SaleRecord(
        id: json['id'] ?? '',
        date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
        customerName: json['customerName'] ?? '',
        waNumber: json['waNumber'] ?? '',
        paymentMethod: json['paymentMethod'] ?? 'Tunai',
        subtotal: (json['subtotal'] ?? 0) as int,
        adminFee: (json['adminFee'] ?? 0) as int,
        discount: (json['discount'] ?? 0) as int,
        total: (json['total'] ?? 0) as int,
        profit: (json['profit'] ?? 0) as int,
        items: List<Map<String, dynamic>>.from(json['items'] ?? []),
      );
}

class DebtRecord {
  String id;
  DateTime date;
  String name;
  String phone;
  int amount;
  String note;
  bool paid;

  DebtRecord({
    required this.id,
    required this.date,
    required this.name,
    this.phone = '',
    required this.amount,
    this.note = '',
    this.paid = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'name': name,
        'phone': phone,
        'amount': amount,
        'note': note,
        'paid': paid,
      };

  factory DebtRecord.fromJson(Map<String, dynamic> json) => DebtRecord(
        id: json['id'] ?? '',
        date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
        name: json['name'] ?? '',
        phone: json['phone'] ?? '',
        amount: (json['amount'] ?? 0) as int,
        note: json['note'] ?? '',
        paid: json['paid'] ?? false,
      );
}

class MutationRecord {
  String id;
  DateTime date;
  String type; // 'modal_awal', 'modal_tambah', 'modal_tarik', 'pengeluaran'
  int amount;
  String note;

  MutationRecord({
    required this.id,
    required this.date,
    required this.type,
    required this.amount,
    required this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'type': type,
        'amount': amount,
        'note': note,
      };

  factory MutationRecord.fromJson(Map<String, dynamic> json) => MutationRecord(
        id: json['id'] ?? '',
        date: DateTime.tryParse(json['date'] ?? '') ?? DateTime.now(),
        type: json['type'] ?? 'pengeluaran',
        amount: (json['amount'] ?? 0) as int,
        note: json['note'] ?? '',
      );
}

String fmtRp(int value) {
  final f = NumberFormat('#,###', 'id_ID');
  return 'Rp${f.format(value).replaceAll(',', '.')}';
}

String fmtDateShort(DateTime dt) => DateFormat('dd/MM/yyyy HH:mm').format(dt);

String normalizeWa(String raw) {
  var num = raw.replaceAll(RegExp(r'\D'), '');
  if (num.startsWith('0')) num = '62${num.substring(1)}';
  return num;
}

String buildReceiptText(SaleRecord rec) {
  final buf = StringBuffer();
  buf.writeln('*DONI PONSEL*');
  buf.writeln('Kualuh, Labuhanbatu Utara');
  buf.writeln('WA: 085188966002 | @doni_ponsell');
  buf.writeln('------------------------------');
  buf.writeln('Tanggal : ${fmtDateShort(rec.date)}');
  if (rec.customerName.isNotEmpty) buf.writeln('Nama    : ${rec.customerName}');
  buf.writeln('Metode  : ${rec.paymentMethod}');
  buf.writeln('------------------------------');
  for (final item in rec.items) {
    final name = item['name'] ?? '';
    final qty = item['qty'] ?? 1;
    final price = item['price'] ?? 0;
    final target = (item['target'] ?? '').toString();
    buf.writeln('$name (x$qty)  ${fmtRp((price as int) * (qty as int))}');
    if (target.isNotEmpty) buf.writeln('  Tujuan: $target');
  }
  buf.writeln('------------------------------');
  if (rec.adminFee > 0) buf.writeln('Admin   : ${fmtRp(rec.adminFee)}');
  if (rec.discount > 0) buf.writeln('Diskon  : -${fmtRp(rec.discount)}');
  buf.writeln('*TOTAL  : ${fmtRp(rec.total)}*');
  buf.writeln('------------------------------');
  buf.writeln('Terima kasih telah berbelanja di DONI PONSEL 🙏');
  return buf.toString();
}

// ==========================================
// DEFAULT CATALOG DONI PONSEL (LENGKAP)
// ==========================================

List<Product> defaultProducts() => [
      // Pulsa
      Product(id: 'p5', name: 'Pulsa 5.000', category: 'Pulsa', cost: 5300, price: 8000),
      Product(id: 'p10', name: 'Pulsa 10.000', category: 'Pulsa', cost: 10300, price: 13000),
      Product(id: 'p15', name: 'Pulsa 15.000', category: 'Pulsa', cost: 15200, price: 18000),
      Product(id: 'p20', name: 'Pulsa 20.000', category: 'Pulsa', cost: 20100, price: 23000),
      Product(id: 'p25', name: 'Pulsa 25.000', category: 'Pulsa', cost: 25100, price: 28000),
      Product(id: 'p30', name: 'Pulsa 30.000', category: 'Pulsa', cost: 30100, price: 33000),
      Product(id: 'p40', name: 'Pulsa 40.000', category: 'Pulsa', cost: 39900, price: 43000),
      Product(id: 'p50', name: 'Pulsa 50.000', category: 'Pulsa', cost: 49900, price: 53000),
      Product(id: 'p75', name: 'Pulsa 75.000', category: 'Pulsa', cost: 74700, price: 78000),
      Product(id: 'p100', name: 'Pulsa 100.000', category: 'Pulsa', cost: 99500, price: 103000),
      // XL Akrab
      Product(id: 'ak1', name: 'Akrab Super Mini 13-32GB', category: 'XL Akrab', operatorTag: 'XL', cost: 42000, price: 46000, status: 'gangguan', note: '28 hari'),
      Product(id: 'ak2', name: 'Akrab Super Mini 13-30GB', category: 'XL Akrab', operatorTag: 'XL', cost: 42500, price: 46750, status: 'gangguan', note: '28 hari'),
      Product(id: 'ak3', name: 'Akrab Super Mini V2 19-38GB', category: 'XL Akrab', operatorTag: 'XL', cost: 45000, price: 49000, status: 'gangguan', note: '28 hari'),
      Product(id: 'ak4', name: 'Akrab Extra Mini 25-44GB', category: 'XL Akrab', operatorTag: 'XL', cost: 48000, price: 52000, status: 'gangguan', note: '28 hari'),
      Product(id: 'ak5', name: 'Akrab Mini 31-49GB (28hr)', category: 'XL Akrab', operatorTag: 'XL', cost: 51000, price: 56000, note: '28 hari'),
      Product(id: 'ak6', name: 'Akrab Mini 31-48GB (28hr)', category: 'XL Akrab', operatorTag: 'XL', cost: 51500, price: 56500, note: '28 hari'),
      Product(id: 'ak7', name: 'Akrab Big 40-65GB (28hr)', category: 'XL Akrab', operatorTag: 'XL', cost: 64000, price: 70000, note: '28 hari'),
      // Paket Data: Indosat
      Product(id: 'is1', name: 'Indosat Freedom 3GB 30hr', category: 'Paket Data', operatorTag: 'Indosat', cost: 16000, price: 20000),
      Product(id: 'is2', name: 'Indosat Freedom 5GB 30hr', category: 'Paket Data', operatorTag: 'Indosat', cost: 23000, price: 28000),
      Product(id: 'is3', name: 'Indosat Freedom 10GB 30hr', category: 'Paket Data', operatorTag: 'Indosat', cost: 36000, price: 42000),
      Product(id: 'is4', name: 'Indosat Freedom 20GB 30hr', category: 'Paket Data', operatorTag: 'Indosat', cost: 58000, price: 65000),
      // Paket Data: Tri Happy
      Product(id: 'tr1', name: 'Tri Happy 4GB 30hr', category: 'Paket Data', operatorTag: 'Tri', cost: 18500, price: 22000),
      Product(id: 'tr2', name: 'Tri Happy 6GB 30hr', category: 'Paket Data', operatorTag: 'Tri', cost: 24000, price: 28000),
      Product(id: 'tr3', name: 'Tri Happy 12GB 30hr', category: 'Paket Data', operatorTag: 'Tri', cost: 39000, price: 45000),
      Product(id: 'tr4', name: 'Tri Happy 25GB 30hr', category: 'Paket Data', operatorTag: 'Tri', cost: 64000, price: 70000),
      // Paket Data: by.U
      Product(id: 'by1', name: 'by.U Kaget 3GB 14hr', category: 'Paket Data', operatorTag: 'by.U', cost: 13000, price: 16000),
      Product(id: 'by2', name: 'by.U Yang Bikin Nagih 10GB 30hr', category: 'Paket Data', operatorTag: 'by.U', cost: 34000, price: 39000),
      Product(id: 'by3', name: 'by.U Yang Bikin Nagih 20GB 30hr', category: 'Paket Data', operatorTag: 'by.U', cost: 52000, price: 58000),
      // Paket Data: Smartfren Nonstop App
      Product(id: 'sf1', name: 'Smartfren Nonstop 3GB 14hr', category: 'Paket Data', operatorTag: 'Smartfren', cost: 16500, price: 20000),
      Product(id: 'sf2', name: 'Smartfren Nonstop 6GB 28hr', category: 'Paket Data', operatorTag: 'Smartfren', cost: 29000, price: 34000),
      Product(id: 'sf3', name: 'Smartfren Nonstop 12GB 28hr', category: 'Paket Data', operatorTag: 'Smartfren', cost: 42000, price: 48000),
      Product(id: 'sf4', name: 'Smartfren Nonstop 30GB 28hr', category: 'Paket Data', operatorTag: 'Smartfren', cost: 69000, price: 76000),
      Product(id: 'sf5', name: 'Smartfren Nonstop 45GB 28hr', category: 'Paket Data', operatorTag: 'Smartfren', cost: 92000, price: 100000),
      // Paket Data: AXIS & XL Super Hemat
      Product(id: 'ax1', name: 'AXIS Super Hemat 30GB 30hr', category: 'Paket Data', operatorTag: 'AXIS & XL', cost: 52000, price: 58000),
      Product(id: 'ax2', name: 'AXIS Super Hemat 50GB 30hr', category: 'Paket Data', operatorTag: 'AXIS & XL', cost: 74000, price: 82000),
      Product(id: 'ax3', name: 'XL Super Hemat 80GB 30hr', category: 'Paket Data', operatorTag: 'AXIS & XL', cost: 98000, price: 108000),
      Product(id: 'ax4', name: 'XL Super Hemat 163GB 30hr', category: 'Paket Data', operatorTag: 'AXIS & XL', cost: 145000, price: 158000),
      // E-Wallet
      Product(id: 'dn20', name: 'Topup DANA 20.000', category: 'Topup DANA', cost: 20500, price: 23000),
      Product(id: 'dn50', name: 'Topup DANA 50.000', category: 'Topup DANA', cost: 50500, price: 53000),
      Product(id: 'dn100', name: 'Topup DANA 100.000', category: 'Topup DANA', cost: 100500, price: 103000),
      Product(id: 'gp20', name: 'Topup GoPay 20.000', category: 'Topup GoPay', cost: 20800, price: 23000),
      Product(id: 'gp50', name: 'Topup GoPay 50.000', category: 'Topup GoPay', cost: 50800, price: 53000),
      Product(id: 'gp100', name: 'Topup GoPay 100.000', category: 'Topup GoPay', cost: 100800, price: 103000),
      // Game FF & Membership
      Product(id: 'ff50', name: 'FF 50 Diamond', category: 'Free Fire', cost: 7200, price: 10000),
      Product(id: 'ff70', name: 'FF 70 Diamond', category: 'Free Fire', cost: 9200, price: 12000),
      Product(id: 'ff140', name: 'FF 140 Diamond', category: 'Free Fire', cost: 18500, price: 22000),
      Product(id: 'ff355', name: 'FF 355 Diamond', category: 'Free Fire', cost: 46500, price: 52000),
      Product(id: 'ff720', name: 'FF 720 Diamond', category: 'Free Fire', cost: 93000, price: 102000),
      Product(id: 'ffm1', name: 'Membership Mingguan 50 DM', category: 'Free Fire', cost: 27500, price: 32000),
      Product(id: 'ffm2', name: 'Membership Bulanan 50 DM', category: 'Free Fire', cost: 82000, price: 92000),
      Product(id: 'ffbp', name: 'Booyah Pass BP Card', category: 'Free Fire', cost: 43000, price: 50000),
      Product(id: 'fflv1', name: 'Level Up Pass Lv 6', category: 'Free Fire', cost: 5500, price: 8000),
      Product(id: 'fflv2', name: 'Level Up Pass Lv 30', category: 'Free Fire', cost: 14500, price: 18000),
      // Token PLN
      Product(id: 'pln20', name: 'Token PLN 20.000', category: 'Token PLN', cost: 20500, price: 23000),
      Product(id: 'pln50', name: 'Token PLN 50.000', category: 'Token PLN', cost: 50500, price: 53000),
      Product(id: 'pln100', name: 'Token PLN 100.000', category: 'Token PLN', cost: 100500, price: 103000),
      Product(id: 'pln200', name: 'Token PLN 200.000', category: 'Token PLN', cost: 200500, price: 203000),
      // Tagihan & Paket TV
      Product(id: 'tg1', name: 'Bayar Listrik Pascabayar', category: 'Tagihan', cost: 0, price: 3000),
      Product(id: 'tg2', name: 'Bayar BPJS Kesehatan', category: 'Tagihan', cost: 0, price: 3000),
      Product(id: 'tv1', name: 'K-Vision Paket Cling 30hr', category: 'Paket TV', cost: 10000, price: 15000),
      Product(id: 'tv2', name: 'Nex Parabola Paket Bola 30hr', category: 'Paket TV', cost: 39000, price: 45000),
      // Aksesoris
      Product(id: 'aks1', name: 'Kabel Data Type-C Fast', category: 'Aksesoris', cost: 12000, price: 25000),
      Product(id: 'aks2', name: 'Tempered Glass Full', category: 'Aksesoris', cost: 8000, price: 20000),
      Product(id: 'aks3', name: 'Kepala Charger 20W', category: 'Aksesoris', cost: 22000, price: 40000),
      Product(id: 'aks4', name: 'Earphone Kabel Bass', category: 'Aksesoris', cost: 10000, price: 25000),
    ];

// ==========================================
// MAIN SHELL
// ==========================================

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;
  bool _hideSaldo = false;

  List<Product> _products = [];
  List<CartItem> _cart = [];
  List<SaleRecord> _sales = [];
  List<DebtRecord> _debts = [];
  List<MutationRecord> _mutations = [];
  Map<String, String> _categoryImages = {};

  final List<Map<String, dynamic>> _menuItems = [
    {'label': 'Pulsa', 'icon': Icons.flash_on_rounded, 'color': Color(0xFF16A34A), 'bg': Color(0xFFDCFCE7)},
    {'label': 'Paket Data', 'icon': Icons.language_rounded, 'color': Color(0xFF2563EB), 'bg': Color(0xFFDBEAFE)},
    {'label': 'XL Akrab', 'icon': Icons.group_rounded, 'color': Color(0xFF0EA5E9), 'bg': Color(0xFFE0F2FE)},
    {'label': 'Topup DANA', 'icon': Icons.account_balance_wallet_rounded, 'color': Color(0xFF0284C7), 'bg': Color(0xFFE0F2FE)},
    {'label': 'Topup GoPay', 'icon': Icons.wallet_rounded, 'color': Color(0xFF059669), 'bg': Color(0xFFD1FAE5)},
    {'label': 'Free Fire', 'icon': Icons.sports_esports_rounded, 'color': Color(0xFFE11D48), 'bg': Color(0xFFFFE4E6)},
    {'label': 'Token PLN', 'icon': Icons.bolt_rounded, 'color': Color(0xFFD97706), 'bg': Color(0xFFFEF3C7)},
    {'label': 'Tagihan', 'icon': Icons.receipt_long_rounded, 'color': Color(0xFF475569), 'bg': Color(0xFFF1F5F9)},
    {'label': 'Paket TV', 'icon': Icons.tv_rounded, 'color': Color(0xFF9333EA), 'bg': Color(0xFFF3E8FF)},
    {'label': 'Aksesoris', 'icon': Icons.headphones_rounded, 'color': Color(0xFF0D9488), 'bg': Color(0xFFCCFBF1)},
  ];

  final ImagePicker _picker = ImagePicker();
  DateTime _filterFrom = DateTime(2021, 1, 1);
  DateTime _filterTo = DateTime.now().add(const Duration(days: 1));

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final prodStr = prefs.getString('dp_products');
    final salesStr = prefs.getString('dp_sales');
    final debtsStr = prefs.getString('dp_debts');
    final mutStr = prefs.getString('dp_mutations');
    final catImgStr = prefs.getString('dp_cat_images');

    setState(() {
      if (prodStr != null) {
        final list = jsonDecode(prodStr) as List;
        _products = list.map((e) => Product.fromJson(e)).toList();
      } else {
        _products = defaultProducts();
      }
      if (salesStr != null) {
        final list = jsonDecode(salesStr) as List;
        _sales = list.map((e) => SaleRecord.fromJson(e)).toList();
      }
      if (debtsStr != null) {
        final list = jsonDecode(debtsStr) as List;
        _debts = list.map((e) => DebtRecord.fromJson(e)).toList();
      }
      if (mutStr != null) {
        final list = jsonDecode(mutStr) as List;
        _mutations = list.map((e) => MutationRecord.fromJson(e)).toList();
      }
      if (catImgStr != null) {
        _categoryImages = Map<String, String>.from(jsonDecode(catImgStr));
      }
    });
  }

  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('dp_products', jsonEncode(_products.map((e) => e.toJson()).toList()));
    await prefs.setString('dp_sales', jsonEncode(_sales.map((e) => e.toJson()).toList()));
    await prefs.setString('dp_debts', jsonEncode(_debts.map((e) => e.toJson()).toList()));
    await prefs.setString('dp_mutations', jsonEncode(_mutations.map((e) => e.toJson()).toList()));
    await prefs.setString('dp_cat_images', jsonEncode(_categoryImages));
  }

  int get _totalModal {
    int sum = 0;
    for (final m in _mutations) {
      if (m.type == 'modal_awal' || m.type == 'modal_tambah') {
        sum += m.amount;
      } else {
        sum -= m.amount;
      }
    }
    return sum;
  }

  int get _totalProfit => _sales.fold(0, (a, b) => a + b.profit);
  int get _cartCount => _cart.fold(0, (a, b) => a + b.qty);

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat Pagi';
    if (h < 15) return 'Selamat Siang';
    if (h < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  void _addToCart(Product p) {
    setState(() {
      final idx = _cart.indexWhere((c) => c.product.id == p.id);
      if (idx >= 0) {
        _cart[idx].qty++;
      } else {
        _cart.add(CartItem(product: p));
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${p.name} masuk keranjang'),
        duration: const Duration(milliseconds: 900),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickBatchCategoryPhoto(String category) async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (file == null) return;
    setState(() {
      _categoryImages[category] = file.path;
      for (final p in _products) {
        if (p.category == category) {
          p.imagePath = file.path;
        }
      }
    });
    await _saveAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Foto diterapkan ke semua produk $category')),
    );
  }

  Future<void> _exportCsv() async {
    final filtered = _sales.where((s) => !s.date.isBefore(_filterFrom) && !s.date.isAfter(_filterTo)).toList();
    final buf = StringBuffer();
    buf.writeln('ID,Tanggal,Pelanggan,Metode,Subtotal,Admin,Diskon,Total,Laba,Produk');
    for (final s in filtered) {
      final items = s.items.map((e) => '${e['name']} x${e['qty']}').join('; ');
      buf.writeln('"${s.id}","${fmtDateShort(s.date)}","${s.customerName}","${s.paymentMethod}",${s.subtotal},${s.adminFee},${s.discount},${s.total},${s.profit},"$items"');
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/rekap_doni_ponsel.csv');
    await file.writeAsString(buf.toString());
    await Share.shareXFiles([XFile(file.path)], text: 'Rekap Penjualan DONI PONSEL');
  }

  Future<void> _exportBackupJson() async {
    final payload = {
      'version': '1.7.4',
      'exportedAt': DateTime.now().toIso8601String(),
      'products': _products.map((e) => e.toJson()).toList(),
      'sales': _sales.map((e) => e.toJson()).toList(),
      'debts': _debts.map((e) => e.toJson()).toList(),
      'mutations': _mutations.map((e) => e.toJson()).toList(),
      'categoryImages': _categoryImages,
    };
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/backup_doni_ponsel_v1_7_3.json');
    await file.writeAsString(jsonEncode(payload));
    await Share.shareXFiles([XFile(file.path)], text: 'Backup Data Kasir Doni Ponsel v1.7.4');
  }

  void _openCategoryPage(String category) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CategoryDetailPage(
          category: category,
          products: _products.where((p) => p.category == category).toList(),
          categoryImage: _categoryImages[category],
          onAddToCart: _addToCart,
          onBatchPhoto: () => _pickBatchCategoryPhoto(category),
          onProductUpdated: () {
            setState(() {});
            _saveAll();
          },
          onProductAdded: (Product newP) {
            setState(() => _products.insert(0, newP));
            _saveAll();
          },
          onProductDeleted: (p) {
            setState(() {
              _products.removeWhere((x) => x.id == p.id);
            });
            _saveAll();
          },
        ),
      ),
    );
  }

  void _showReceiptDialog(SaleRecord rec) {
    final receiptText = buildReceiptText(rec);
    final waCtrl = TextEditingController(text: rec.waNumber);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Transaksi Berhasil & Struk'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE2E8F0))),
                child: Text(receiptText, style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: waCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'No. WA Kirim Struk (opsional)', border: OutlineInputBorder(), isDense: true),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: receiptText));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Struk disalin')));
            },
            child: const Text('Salin'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Kirim WA'),
            onPressed: () async {
              final num = normalizeWa(waCtrl.text);
              final encoded = Uri.encodeComponent(receiptText);
              final uri = Uri.parse(num.isEmpty ? 'https://wa.me/?text=$encoded' : 'https://wa.me/$num?text=$encoded');
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
        ],
      ),
    );
  }

  void _openCartSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CartCheckoutSheet(
        cart: _cart,
        onChanged: () => setState(() {}),
        onCheckoutDone: (SaleRecord record) {
          setState(() {
            _sales.insert(0, record);
            if (record.paymentMethod == 'Kasbon') {
              _debts.insert(
                0,
                DebtRecord(
                  id: 'd_${DateTime.now().millisecondsSinceEpoch}',
                  date: record.date,
                  name: record.customerName.isEmpty ? 'Pelanggan' : record.customerName,
                  phone: record.waNumber,
                  amount: record.total,
                  note: record.items.map((e) => e['name']).join(', '),
                ),
              );
            }
            _cart.clear();
          });
          _saveAll();
          _showReceiptDialog(record);
        },
      ),
    );
  }

  void _showAddOldSaleDialog() {
    final nameCtrl = TextEditingController();
    final custCtrl = TextEditingController();
    final costCtrl = TextEditingController(text: '0');
    final priceCtrl = TextEditingController(text: '0');
    String method = 'Tunai';
    DateTime pickedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Input Transaksi Lama (2021+)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Produk / Item')),
                TextField(controller: custCtrl, decoration: const InputDecoration(labelText: 'Nama Pelanggan (opsional)')),
                TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Modal (Rp)')),
                TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Jual (Rp)')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: method,
                  items: const [
                    DropdownMenuItem(value: 'Tunai', child: Text('Tunai')),
                    DropdownMenuItem(value: 'QRIS', child: Text('QRIS')),
                    DropdownMenuItem(value: 'Transfer', child: Text('Transfer')),
                    DropdownMenuItem(value: 'Kasbon', child: Text('Kasbon')),
                  ],
                  onChanged: (v) => setS(() => method = v!),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(context: ctx, initialDate: pickedDate, firstDate: DateTime(2021, 1, 1), lastDate: DateTime(2030, 12, 31));
                    if (d != null) setS(() => pickedDate = d);
                  },
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text('Tanggal: ${DateFormat("dd/MM/yyyy").format(pickedDate)}'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () {
                final cost = int.tryParse(costCtrl.text) ?? 0;
                final price = int.tryParse(priceCtrl.text) ?? 0;
                if (price <= 0) return;
                final rec = SaleRecord(
                  id: 'old_${DateTime.now().millisecondsSinceEpoch}',
                  date: pickedDate,
                  customerName: custCtrl.text.trim(),
                  paymentMethod: method,
                  subtotal: price,
                  total: price,
                  profit: price - cost,
                  items: [
                    {'name': nameCtrl.text.trim().isEmpty ? 'Transaksi Manual' : nameCtrl.text.trim(), 'qty': 1, 'price': price, 'target': ''}
                  ],
                );
                setState(() {
                  _sales.insert(0, rec);
                  if (method == 'Kasbon') {
                    _debts.insert(
                      0,
                      DebtRecord(
                        id: 'd_${DateTime.now().millisecondsSinceEpoch}',
                        date: pickedDate,
                        name: rec.customerName.isEmpty ? 'Pelanggan' : rec.customerName,
                        amount: price,
                        note: rec.items.first['name'].toString(),
                      ),
                    );
                  }
                });
                _saveAll();
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeMenu(),
      _buildHistoryPage(),
      _buildMutasiPage(),
      _buildAccountPage(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: pages),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        onPressed: _openCartSheet,
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.shopping_cart_rounded, size: 28),
            if (_cartCount > 0)
              Positioned(
                right: -6,
                top: -6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
                  child: Text('$_cartCount', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        color: Colors.white,
        elevation: 10,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navBtn(0, Icons.home_rounded, 'Menu'),
              _navBtn(1, Icons.history_rounded, 'Riwayat'),
              const SizedBox(width: 48),
              _navBtn(2, Icons.account_balance_wallet_outlined, 'Mutasi'),
              _navBtn(3, Icons.person_outline_rounded, 'Akun'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navBtn(int idx, IconData icon, String label) {
    final active = _tabIndex == idx;
    final color = active ? const Color(0xFF2563EB) : const Color(0xFF64748B);
    return InkWell(
      onTap: () => setState(() => _tabIndex = idx),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeMenu() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 48, 16, 22),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF1D4ED8), Color(0xFF3B82F6)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Hai, DONI ADRIAN', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                          Text(_greeting(), style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 13)),
                        ],
                      ),
                    ),
                    _glassIcon(Icons.notifications_none_rounded, () {}),
                    const SizedBox(width: 8),
                    _glassIcon(Icons.headset_mic_outlined, () {}),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text('SALDO MODAL', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () => setState(() => _hideSaldo = !_hideSaldo),
                                  child: Icon(_hideSaldo ? Icons.visibility_off : Icons.visibility, color: Colors.white, size: 16),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(_hideSaldo ? 'Rp ••••••' : fmtRp(_totalModal), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(99)),
                              child: Text('★ ${_hideSaldo ? "•••" : fmtRp(_totalProfit)} Laba Bersih', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ),
                      _quickAction(Icons.qr_code_2_rounded, 'QRIS', () {}),
                      const SizedBox(width: 10),
                      _quickAction(Icons.add_card_rounded, 'Modal', () => setState(() => _tabIndex = 2)),
                      const SizedBox(width: 10),
                      _quickAction(Icons.bar_chart_rounded, 'Rekap', () => setState(() => _tabIndex = 1)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Layanan Favorit', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
                TextButton.icon(
                  onPressed: () => setState(() => _tabIndex = 3),
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: const Text('Kelola', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, childAspectRatio: 0.78, mainAxisSpacing: 8, crossAxisSpacing: 4),
              itemCount: _menuItems.length,
              itemBuilder: (_, i) {
                final item = _menuItems[i];
                final label = item['label'] as String;
                final imgPath = _categoryImages[label];
                return InkWell(
                  onTap: () => _openCategoryPage(label),
                  borderRadius: BorderRadius.circular(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: item['bg'] as Color,
                          borderRadius: BorderRadius.circular(16),
                          image: imgPath != null && File(imgPath).existsSync()
                              ? DecorationImage(image: FileImage(File(imgPath)), fit: BoxFit.cover)
                              : null,
                        ),
                        child: imgPath != null && File(imgPath).existsSync()
                            ? null
                            : Icon(item['icon'] as IconData, color: item['color'] as Color, size: 26),
                      ),
                      const SizedBox(height: 6),
                      Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
                    ],
                  ),
                );
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
            child: Text('Yuk Cek Promonya Disini ?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
          ),
          SizedBox(
            height: 132,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _promoCard('TOP UP GAME', 'Diamond habis? TOP UP!', 'Game FF & Membership Murah', [const Color(0xFF1E3A8A), const Color(0xFF2563EB)], () => _openCategoryPage('Free Fire')),
                const SizedBox(width: 12),
                _promoCard('KUOTA HEMAT', 'KUOTA AKRAB & DATA', 'Indosat, Tri, Smartfren, XL', [const Color(0xFF0F766E), const Color(0xFF14B8A6)], () => _openCategoryPage('XL Akrab')),
              ],
            ),
          ),
          const SizedBox(height: 36),
        ],
      ),
    );
  }

  Widget _glassIcon(IconData icon, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      );

  Widget _quickAction(IconData icon, String label, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _promoCard(String tag, String title, String sub, List<Color> colors, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 245,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(gradient: LinearGradient(colors: colors), borderRadius: BorderRadius.circular(18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFFFACC15), borderRadius: BorderRadius.circular(6)),
                child: Text(tag, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
              ),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(sub, style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12)),
            ],
          ),
        ),
      );

  // ==========================================
  // RIWAYAT & REKAP (BACKDATE 2021+ & EXPORT CSV)
  // ==========================================

  Widget _buildHistoryPage() {
    final filtered = _sales.where((s) => !s.date.isBefore(_filterFrom) && !s.date.isAfter(_filterTo)).toList();
    final omzet = filtered.fold(0, (a, b) => a + b.total);
    final laba = filtered.fold(0, (a, b) => a + b.profit);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat & Rekap', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        actions: [
          IconButton(tooltip: 'Input Transaksi Lama', icon: const Icon(Icons.add_circle_outline_rounded), onPressed: _showAddOldSaleDialog),
          IconButton(tooltip: 'Export CSV', icon: const Icon(Icons.download_rounded), onPressed: _exportCsv),
          IconButton(
            tooltip: 'Filter Tanggal',
            icon: const Icon(Icons.date_range_rounded),
            onPressed: () async {
              final picked = await showDateRangePicker(
                context: context,
                firstDate: DateTime(2021, 1, 1),
                lastDate: DateTime(2030, 12, 31),
                initialDateRange: DateTimeRange(start: _filterFrom, end: _filterTo.isAfter(DateTime.now()) ? DateTime.now() : _filterTo),
              );
              if (picked != null) {
                setState(() {
                  _filterFrom = picked.start;
                  _filterTo = DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59);
                });
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(child: _statBox('Omzet', fmtRp(omzet), const Color(0xFF2563EB))),
                const SizedBox(width: 10),
                Expanded(child: _statBox('Laba Bersih', fmtRp(laba), const Color(0xFF16A34A))),
                const SizedBox(width: 10),
                Expanded(child: _statBox('Transaksi', '${filtered.length}', const Color(0xFF0F172A))),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(child: Text('Belum ada transaksi pada rentang tanggal ini.', style: TextStyle(color: Color(0xFF64748B))))
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final s = filtered[i];
                      return Card(
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          onTap: () => _showReceiptDialog(s),
                          title: Text('${fmtRp(s.total)} • ${s.paymentMethod}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text('${fmtDateShort(s.date)}\n${s.items.map((e) => e['name']).join(', ')}'),
                          isThreeLine: true,
                          trailing: IconButton(
                            icon: const Icon(Icons.edit_calendar_rounded, color: Color(0xFF2563EB)),
                            onPressed: () async {
                              final d = await showDatePicker(context: context, initialDate: s.date, firstDate: DateTime(2021, 1, 1), lastDate: DateTime(2030, 12, 31));
                              if (d != null) {
                                setState(() => s.date = DateTime(d.year, d.month, d.day, s.date.hour, s.date.minute));
                                _saveAll();
                              }
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            const SizedBox(height: 2),
            Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
          ],
        ),
      );

  // ==========================================
  // MUTASI & MODAL USAHA
  // ==========================================

  Widget _buildMutasiPage() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mutasi & Modal Usaha', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.add_rounded), onPressed: _showAddMutationDialog),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: const Color(0xFF2563EB), borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total Saldo Modal Aktif', style: TextStyle(color: Colors.white70, fontSize: 12)),
                Text(fmtRp(_totalModal), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Expanded(
            child: _mutations.isEmpty
                ? const Center(child: Text('Belum ada mutasi modal / pengeluaran. Tekan + untuk menambah.', style: TextStyle(color: Color(0xFF64748B))))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: _mutations.length,
                    itemBuilder: (_, i) {
                      final m = _mutations[i];
                      final isPlus = m.type == 'modal_awal' || m.type == 'modal_tambah';
                      return Card(
                        color: Colors.white,
                        child: ListTile(
                          leading: Icon(isPlus ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded, color: isPlus ? Colors.green : Colors.red),
                          title: Text(m.note.isEmpty ? m.type : m.note, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(fmtDateShort(m.date)),
                          trailing: Text('${isPlus ? '+' : '-'}${fmtRp(m.amount)}', style: TextStyle(fontWeight: FontWeight.w800, color: isPlus ? Colors.green : Colors.red)),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showAddMutationDialog() {
    String type = 'modal_tambah';
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime pickedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Tambah Mutasi Modal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: type,
                items: const [
                  DropdownMenuItem(value: 'modal_awal', child: Text('Modal Awal (+)')),
                  DropdownMenuItem(value: 'modal_tambah', child: Text('Tambah Modal (+)')),
                  DropdownMenuItem(value: 'modal_tarik', child: Text('Tarik Modal (-)')),
                  DropdownMenuItem(value: 'pengeluaran', child: Text('Pengeluaran (-)')),
                ],
                onChanged: (v) => setS(() => type = v!),
              ),
              TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nominal (Rp)')),
              TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Keterangan')),
              TextButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(context: ctx, initialDate: pickedDate, firstDate: DateTime(2021, 1, 1), lastDate: DateTime(2030, 12, 31));
                  if (d != null) setS(() => pickedDate = d);
                },
                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text('Tanggal: ${DateFormat("dd/MM/yyyy").format(pickedDate)}'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () {
                final amt = int.tryParse(amtCtrl.text) ?? 0;
                if (amt <= 0) return;
                setState(() {
                  _mutations.insert(0, MutationRecord(id: 'm_${DateTime.now().millisecondsSinceEpoch}', date: pickedDate, type: type, amount: amt, note: noteCtrl.text));
                });
                _saveAll();
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // AKUN, BACKUP & BUKU HUTANG
  // ==========================================

  Widget _buildAccountPage() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('DONI PONSEL • Akun & Buku Hutang', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: Colors.white,
            child: ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFF2563EB), child: Icon(Icons.storefront_rounded, color: Colors.white)),
              title: const Text('DONI PONSEL', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('Kualuh, Labuhanbatu Utara • @doni_ponsell • v1.7.4'),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _exportCsv,
                  icon: const Icon(Icons.table_view_rounded, size: 18),
                  label: const Text('Export CSV'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _exportBackupJson,
                  icon: const Icon(Icons.backup_rounded, size: 18),
                  label: const Text('Backup JSON'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Buku Hutang & Piutang', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          if (_debts.isEmpty)
            const Card(color: Colors.white, child: Padding(padding: EdgeInsets.all(16), child: Text('Belum ada catatan hutang/kasbon.')))
          else
            ..._debts.map((d) => Card(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(d.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(color: d.paid ? Colors.green.shade100 : Colors.red.shade100, borderRadius: BorderRadius.circular(8)),
                              child: Text(d.paid ? 'LUNAS' : 'BELUM LUNAS', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: d.paid ? Colors.green.shade800 : Colors.red.shade800)),
                            ),
                          ],
                        ),
                        Text('${fmtRp(d.amount)} • ${fmtDateShort(d.date)}', style: const TextStyle(color: Color(0xFF475569))),
                        if (d.note.isNotEmpty) Text(d.note, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            if (!d.paid)
                              ElevatedButton.icon(
                                onPressed: () => _openTagihWaDialog(d),
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
                                icon: const Icon(Icons.chat_rounded, size: 16),
                                label: const Text('Tagih via WA'),
                              ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () {
                                setState(() => d.paid = !d.paid);
                                _saveAll();
                              },
                              child: Text(d.paid ? 'Tandai Belum Lunas' : 'Tandai Lunas'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  void _openTagihWaDialog(DebtRecord d) {
    final phoneCtrl = TextEditingController(text: d.phone);
    int tplIndex = 0;

    String buildMsg(int idx) {
      if (idx == 0) {
        return 'Assalamualaikum Kak ${d.name}, mohon izin mengingatkan untuk catatan bon di DONI PONSEL sebesar ${fmtRp(d.amount)} (${d.note}). Terima kasih banyak sebelumnya 🙏';
      } else if (idx == 1) {
        return 'Yth. Kak ${d.name}, ini adalah pengingat pembayaran dari DONI PONSEL sebesar ${fmtRp(d.amount)} untuk transaksi: ${d.note}. Mohon konfirmasi jika sudah melakukan pembayaran. Terima kasih.';
      } else {
        return 'Halo Kak ${d.name}, pengingat tagihan DONI PONSEL sebesar ${fmtRp(d.amount)} ya. Terima kasih 🙏';
      }
    }

    final msgCtrl = TextEditingController(text: buildMsg(0));

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Tagih Hutang via WhatsApp'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Nomor WA (contoh: 081234567890)')),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(label: const Text('Sopan'), selected: tplIndex == 0, onSelected: (_) => setS(() { tplIndex = 0; msgCtrl.text = buildMsg(0); })),
                    ChoiceChip(label: const Text('Formal'), selected: tplIndex == 1, onSelected: (_) => setS(() { tplIndex = 1; msgCtrl.text = buildMsg(1); })),
                    ChoiceChip(label: const Text('Singkat'), selected: tplIndex == 2, onSelected: (_) => setS(() { tplIndex = 2; msgCtrl.text = buildMsg(2); })),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(controller: msgCtrl, maxLines: 5, decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Pesan Penagihan')),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: msgCtrl.text));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Teks disalin')));
              },
              child: const Text('Salin Teks'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white),
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Kirim WA'),
              onPressed: () async {
                final num = normalizeWa(phoneCtrl.text);
                setState(() => d.phone = phoneCtrl.text.trim());
                await _saveAll();
                final encoded = Uri.encodeComponent(msgCtrl.text);
                final uri = Uri.parse(num.isEmpty ? 'https://wa.me/?text=$encoded' : 'https://wa.me/$num?text=$encoded');
                await launchUrl(uri, mode: LaunchMode.externalApplication);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// CATEGORY DETAIL PAGE (XL KUOTA AKRAB STYLE)
// ==========================================

class CategoryDetailPage extends StatefulWidget {
  final String category;
  final List<Product> products;
  final String? categoryImage;
  final Function(Product) onAddToCart;
  final VoidCallback onBatchPhoto;
  final VoidCallback onProductUpdated;
  final Function(Product) onProductAdded;
  final Function(Product) onProductDeleted;

  const CategoryDetailPage({
    super.key,
    required this.category,
    required this.products,
    required this.categoryImage,
    required this.onAddToCart,
    required this.onBatchPhoto,
    required this.onProductUpdated,
    required this.onProductAdded,
    required this.onProductDeleted,
  });

  @override
  State<CategoryDetailPage> createState() => _CategoryDetailPageState();
}

class _CategoryDetailPageState extends State<CategoryDetailPage> {
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  bool _isGrid = true;
  bool _sortAsc = true;

  void _showAddProductDialog() {
    final nameCtrl = TextEditingController();
    final costCtrl = TextEditingController(text: '0');
    final priceCtrl = TextEditingController(text: '0');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Tambah Produk (${widget.category})'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Produk')),
            TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Modal (Rp)')),
            TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Jual (Rp)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final newP = Product(
                id: 'cust_${DateTime.now().millisecondsSinceEpoch}',
                name: name,
                category: widget.category,
                cost: int.tryParse(costCtrl.text) ?? 0,
                price: int.tryParse(priceCtrl.text) ?? 0,
                imagePath: widget.categoryImage,
              );
              widget.onProductAdded(newP);
              setState(() => widget.products.insert(0, newP));
              Navigator.pop(ctx);
            },
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  void _editProduct(Product p) {
    final nameCtrl = TextEditingController(text: p.name);
    final costCtrl = TextEditingController(text: '${p.cost}');
    final priceCtrl = TextEditingController(text: '${p.price}');
    String status = p.status;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Edit Produk'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Produk')),
                TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Modal (Rp)')),
                TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Jual (Rp)')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: status,
                  items: const [
                    DropdownMenuItem(value: 'aktif', child: Text('Aktif')),
                    DropdownMenuItem(value: 'gangguan', child: Text('Gangguan')),
                  ],
                  onChanged: (v) => setS(() => status = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                widget.onProductDeleted(p);
                setState(() => widget.products.removeWhere((x) => x.id == p.id));
                Navigator.pop(ctx);
              },
              child: const Text('Hapus', style: TextStyle(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  p.name = nameCtrl.text.trim();
                  p.cost = int.tryParse(costCtrl.text) ?? p.cost;
                  p.price = int.tryParse(priceCtrl.text) ?? p.price;
                  p.status = status;
                });
                widget.onProductUpdated();
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.toLowerCase();
    final list = widget.products.where((p) => p.name.toLowerCase().contains(q)).toList();
    list.sort((a, b) => _sortAsc ? a.price.compareTo(b.price) : b.price.compareTo(a.price));

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        title: Text(widget.category, style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(tooltip: 'Tambah Produk', icon: const Icon(Icons.add_box_outlined), onPressed: _showAddProductDialog),
          IconButton(tooltip: 'Batch Photo Semua Produk', icon: const Icon(Icons.photo_library_rounded), onPressed: widget.onBatchPhoto),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)]),
            child: Column(
              children: [
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.phone_android_rounded),
                    hintText: 'Nomor HP / ID Tujuan',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search_rounded),
                          hintText: 'Cari produk...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(onPressed: () => setState(() => _sortAsc = !_sortAsc), icon: Icon(_sortAsc ? Icons.arrow_upward : Icons.arrow_downward)),
                    IconButton(onPressed: () => setState(() => _isGrid = !_isGrid), icon: Icon(_isGrid ? Icons.view_list_rounded : Icons.grid_view_rounded)),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _isGrid
                ? GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 1.08, crossAxisSpacing: 10, mainAxisSpacing: 10),
                    itemCount: list.length,
                    itemBuilder: (_, i) => _productCard(list[i]),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: list.length,
                    itemBuilder: (_, i) => Padding(padding: const EdgeInsets.only(bottom: 10), child: _productCard(list[i])),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _productCard(Product p) {
    final isDown = p.status == 'gangguan';
    return InkWell(
      onTap: () => widget.onAddToCart(p),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isDown ? const Color(0xFFF8FAFC) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isDown)
              Container(
                margin: const EdgeInsets.only(bottom: 4),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFFDC2626), borderRadius: BorderRadius.circular(4)),
                child: const Text('Gangguan', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
              ),
            Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: isDown ? const Color(0xFF94A3B8) : const Color(0xFF0F172A))),
            const Spacer(),
            Text(fmtRp(p.price), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: isDown ? const Color(0xFF94A3B8) : const Color(0xFF2563EB))),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(isDown ? 'Sedang gangguan' : 'Laba ${fmtRp(p.profit)}', style: const TextStyle(fontSize: 10, color: Color(0xFF64748B))),
                InkWell(
                  onTap: () => _editProduct(p),
                  child: const Row(
                    children: [
                      Icon(Icons.edit_rounded, size: 13, color: Color(0xFF2563EB)),
                      SizedBox(width: 2),
                      Text('Edit', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF2563EB))),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// CART & CHECKOUT SHEET (ITEM MANUAL & TARGET PER BARIS)
// ==========================================

class CartCheckoutSheet extends StatefulWidget {
  final List<CartItem> cart;
  final VoidCallback onChanged;
  final Function(SaleRecord) onCheckoutDone;

  const CartCheckoutSheet({super.key, required this.cart, required this.onChanged, required this.onCheckoutDone});

  @override
  State<CartCheckoutSheet> createState() => _CartCheckoutSheetState();
}

class _CartCheckoutSheetState extends State<CartCheckoutSheet> {
  final TextEditingController _adminCtrl = TextEditingController(text: '0');
  final TextEditingController _discCtrl = TextEditingController(text: '0');
  final TextEditingController _custCtrl = TextEditingController();
  final TextEditingController _waCtrl = TextEditingController();
  String _method = 'Tunai';
  DateTime _txDate = DateTime.now();

  void _addManualItem() {
    final nameCtrl = TextEditingController();
    final costCtrl = TextEditingController(text: '0');
    final priceCtrl = TextEditingController(text: '0');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Item Manual'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Barang / Jasa')),
            TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Modal (Rp)')),
            TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Jual (Rp)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final price = int.tryParse(priceCtrl.text) ?? 0;
              if (name.isEmpty || price <= 0) return;
              final p = Product(
                id: 'man_${DateTime.now().millisecondsSinceEpoch}',
                name: name,
                category: 'Manual',
                cost: int.tryParse(costCtrl.text) ?? 0,
                price: price,
              );
              setState(() => widget.cart.add(CartItem(product: p)));
              widget.onChanged();
              Navigator.pop(ctx);
            },
            child: const Text('Tambahkan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = widget.cart.fold(0, (a, b) => a + (b.product.price * b.qty));
    final costTotal = widget.cart.fold(0, (a, b) => a + (b.product.cost * b.qty));
    final admin = int.tryParse(_adminCtrl.text) ?? 0;
    final disc = int.tryParse(_discCtrl.text) ?? 0;
    final total = subtotal + admin - disc;
    final profit = total - costTotal;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Keranjang & Checkout', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Row(
                children: [
                  TextButton.icon(onPressed: _addManualItem, icon: const Icon(Icons.add_rounded, size: 16), label: const Text('Manual')),
                  TextButton(
                    onPressed: () {
                      setState(() => widget.cart.clear());
                      widget.onChanged();
                    },
                    child: const Text('Kosongkan', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ],
          ),
          Expanded(
            child: ListView(
              children: [
                if (widget.cart.isEmpty)
                  const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('Keranjang masih kosong.'))),
                ...widget.cart.map((c) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: const Color(0xFFF8FAFC), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c.product.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                    Text(fmtRp(c.product.price), style: const TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                              IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () {
                                setState(() {
                                  if (c.qty > 1) { c.qty--; } else { widget.cart.remove(c); }
                                });
                                widget.onChanged();
                              }),
                              Text('${c.qty}', style: const TextStyle(fontWeight: FontWeight.w800)),
                              IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () {
                                setState(() => c.qty++);
                                widget.onChanged();
                              }),
                            ],
                          ),
                          TextFormField(
                            initialValue: c.targetNumber,
                            onChanged: (v) => c.targetNumber = v,
                            decoration: const InputDecoration(hintText: 'Nomor tujuan / ID (opsional)', isDense: true, border: UnderlineInputBorder()),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    )),
                const Divider(),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _adminCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Biaya Admin (Rp)'))),
                    const SizedBox(width: 12),
                    Expanded(child: TextField(controller: _discCtrl, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Diskon (Rp)'))),
                  ],
                ),
                TextField(controller: _custCtrl, decoration: const InputDecoration(labelText: 'Nama Pelanggan (opsional)')),
                TextField(controller: _waCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'No. WA Kirim Struk (terpisah)')),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Tunai', 'QRIS', 'Transfer', 'Kasbon'].map((m) => ChoiceChip(
                        label: Text(m),
                        selected: _method == m,
                        onSelected: (_) => setState(() => _method = m),
                      )).toList(),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(context: context, initialDate: _txDate, firstDate: DateTime(2021, 1, 1), lastDate: DateTime(2030, 12, 31));
                    if (d != null) setState(() => _txDate = d);
                  },
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: Text('Tanggal Transaksi: ${DateFormat("dd/MM/yyyy").format(_txDate)}'),
                ),
              ],
            ),
          ),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total Tagihan', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                  Text(fmtRp(total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF2563EB))),
                  Text('Est. Laba ${fmtRp(profit)}', style: const TextStyle(fontSize: 11, color: Colors.green)),
                ],
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
                onPressed: widget.cart.isEmpty ? null : () {
                  final rec = SaleRecord(
                    id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
                    date: _txDate,
                    customerName: _custCtrl.text.trim(),
                    waNumber: _waCtrl.text.trim(),
                    paymentMethod: _method,
                    subtotal: subtotal,
                    adminFee: admin,
                    discount: disc,
                    total: total,
                    profit: profit,
                    items: widget.cart.map((c) => {'name': c.product.name, 'qty': c.qty, 'price': c.product.price, 'target': c.targetNumber}).toList(),
                  );
                  widget.onCheckoutDone(rec);
                  Navigator.pop(context);
                },
                child: Text(_method == 'Kasbon' ? 'Simpan Kasbon' : 'Proses Bayar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
