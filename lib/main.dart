import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorSchemeSeed: const Color(0xFFA9561A), scaffoldBackgroundColor: const Color(0xFFFBF3E4)),
    home: const Home()));

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Map<String, dynamic> d = {'p': [], 'days': {}, 'me': {}, 'ur': false};
  SharedPreferences? sp;
  int tab = 0;
  DateTime date = DateTime.now();

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((s) => setState(() {
          sp = s;
          final x = s.getString('data');
          if (x != null) d = jsonDecode(x);
        }));
  }

  void save() {
    setState(() {});
    sp?.setString('data', jsonEncode(d));
  }

  bool get ur => d['ur'] == true;
  String t(String en, String u) => ur ? u : en;
  String get key => date.toIso8601String().substring(0, 10);
  String? picked;
  String get month => picked ?? key.substring(0, 7);

  List<String> row(String label, Iterable list) {
    num q = 0, sale = 0, cost = 0;
    for (final e in list) {
      q += e['q'];
      sale += e['q'] * e['s'];
      cost += e['q'] * e['b'];
    }
    return [label, '$q', 'Rs $sale', 'Rs $cost', 'Rs ${sale - cost}'];
  }

  List<String> get head => [t('Date', 'تاریخ'), t('Qty', 'تعداد'), t('Sales', 'سیل'), t('Wholesaler', 'ہول سیلر'), t('Profit', 'منافع')];

  /// product id == null : total sheet, warna sirf us product ki sheet
  List<List<String>> sheet([String? id]) {
    final rows = <List<String>>[];
    final all = [];
    for (final k in (d['days'].keys.toList()..sort())) {
      if (!k.startsWith(month)) continue;
      final Map day = d['days'][k];
      final list = [for (final i in day.keys) if (id == null || i == id) day[i]];
      if (list.isEmpty) continue;
      all.addAll(list);
      rows.add(row(k.substring(5), list));
    }
    return rows..add(row(t('Total', 'ٹوٹل'), all));
  }

  Future<void> sharePdf() async {
    final font = await PdfGoogleFonts.notoNaskhArabicRegular();
    final me = d['me'];
    final doc = pw.Document();
    doc.addPage(pw.MultiPage(
        theme: pw.ThemeData.withFont(base: font, bold: font),
        textDirection: ur ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (_) => [
              pw.Text('${t('Bakery Accounts', 'بیکری حساب')}  $month', style: const pw.TextStyle(fontSize: 20)),
              pw.Text('${t('Seller', 'سیلر')}: ${me['n'] ?? ''}  ${me['a'] ?? ''}'),
              pw.SizedBox(height: 12),
              pw.TableHelper.fromTextArray(
                  headers: ur ? head.reversed.toList() : head,
                  data: [for (final r in sheet()) ur ? r.reversed.toList() : r]),
            ]));
    await Printing.sharePdf(bytes: await doc.save(), filename: 'hisaab-$month.pdf');
  }

  Future<String?> ask(String label, String value, [bool number = false]) {
    final c = TextEditingController(text: value);
    return showDialog<String>(
        context: context,
        builder: (x) => AlertDialog(
              title: Text(label),
              content: TextField(controller: c, autofocus: true, keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null),
              actions: [TextButton(onPressed: () => Navigator.pop(x, c.text.trim()), child: const Text('OK'))],
            ));
  }

  Future<void> editProduct([Map? p]) async {
    final n = await ask(t('Product name', 'پروڈکٹ کا نام'), p?['n'] ?? '');
    if (n == null || n.isEmpty || !mounted) return;
    final b = num.tryParse(await ask(t('Buy price', 'خرید قیمت'), '${p?['b'] ?? ''}', true) ?? '');
    if (b == null || !mounted) return;
    final s = num.tryParse(await ask(t('Sell price', 'فروخت قیمت'), '${p?['s'] ?? ''}', true) ?? '');
    if (s == null) return;
    final id = p?['id'] ?? '${DateTime.now().microsecondsSinceEpoch}';
    final v = {'id': id, 'n': n, 'b': b, 's': s};
    p == null ? d['p'].add(v) : p.addAll(v);
    final today = d['days'][DateTime.now().toIso8601String().substring(0, 10)];
    today?[id]?.addAll({'n': n, 'b': b, 's': s});
    save();
  }

  Widget table(List<List<String>> rows) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
          columnSpacing: 18,
          columns: [for (final h in head) DataColumn(label: Text(h))],
          rows: [for (final r in rows) DataRow(cells: [for (final c in r) DataCell(Text(c))])]));

  num get monthSale {
    final m = DateTime.now().toIso8601String().substring(0, 7);
    num sum = 0;
    for (final k in d['days'].keys) {
      if (k.startsWith(m)) {
        for (final e in d['days'][k].values) {
          sum += e['q'] * e['s'];
        }
      }
    }
    return sum;
  }

  Widget profile() {
    final me = d['me'];
    Future<void> set(String k, String label) async {
      final x = await ask(label, me[k] ?? '');
      if (x != null) {
        me[k] = x;
        save();
      }
    }

    return Card(
        child: ListTile(
      leading: GestureDetector(
          onTap: () async {
            final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 300, imageQuality: 80);
            if (f != null) {
              me['pic'] = base64Encode(await f.readAsBytes());
              save();
            }
          },
          child: CircleAvatar(
              backgroundImage: me['pic'] == null ? null : MemoryImage(base64Decode(me['pic'])),
              child: me['pic'] == null ? const Icon(Icons.add_a_photo) : null)),
      title: Text(me['n'] ?? t('Seller name', 'سیلر کا نام')),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(me['a'] ?? t('Area', 'علاقہ')),
        PopupMenuButton<String>(
          icon: const Icon(Icons.edit),
          onSelected: (k) => set(k, k == 'n' ? t('Seller name', 'سیلر کا نام') : t('Area', 'علاقہ')),
          itemBuilder: (_) => [
                PopupMenuItem(value: 'n', child: Text(t('Name', 'نام'))),
                PopupMenuItem(value: 'a', child: Text(t('Area', 'علاقہ'))),
              ]),
      ]),
      trailing: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(t('Month sale', 'ماہانہ سیل')),
        Text('Rs $monthSale', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ]),
    ));
  }

  List<Widget> body() {
    if (tab == 0) {
      final Map day = d['days'][key] ?? {};
      return [
        OutlinedButton(
            onPressed: () async {
              final x = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2025), lastDate: DateTime.now());
              if (x != null) setState(() => date = x);
            },
            child: Text(key)),
        for (final p in d['p'])
          Card(
              child: ListTile(
                  title: Text(p['n']),
                  subtitle: Text('Rs ${p['b']} → Rs ${p['s']}'),
                  trailing: Text('${day[p['id']]?['q'] ?? 0}', style: const TextStyle(fontSize: 20)),
                  onTap: () async {
                    final q = int.tryParse(await ask(p['n'], '${day[p['id']]?['q'] ?? ''}', true) ?? '');
                    if (q == null || q < 0) return;
                    final today = d['days'].putIfAbsent(key, () => <String, dynamic>{});
                    final old = today[p['id']];
                    today[p['id']] = {'n': p['n'], 'b': old?['b'] ?? p['b'], 's': old?['s'] ?? p['s'], 'q': q};
                    save();
                  })),
        if (d['p'].isEmpty) Text(t('Add a product in the Products tab.', 'پروڈکٹس میں پروڈکٹ شامل کریں۔')),
        table([row(key.substring(5), day.values)]),
      ];
    }
    if (tab == 1) {
      final names = <String, String>{};
      for (final k in d['days'].keys) {
        if (k.startsWith(month)) d['days'][k].forEach((i, e) => names[i] = e['n']);
      }
      return [
        DropdownButton<String>(
            isExpanded: true,
            value: month,
            items: [
              for (final m in <String>{
                for (var i = 1; i <= 12; i++) '${DateTime.now().year}-${'$i'.padLeft(2, '0')}',
                for (final k in d['days'].keys) '$k'.substring(0, 7),
                month,
              }.toList()
                ..sort())
                DropdownMenuItem(value: m, child: Text(m))
            ],
            onChanged: (m) => setState(() => picked = m)),
        FilledButton.icon(onPressed: sharePdf, icon: const Icon(Icons.share), label: Text(t('Share PDF', 'PDF بھیجیں'))),
        table(sheet()),
        for (final e in names.entries) ExpansionTile(title: Text(e.value), children: [table(sheet(e.key))]),
      ];
    }
    return [
      for (final p in d['p'])
        Card(
            child: Directionality(textDirection: TextDirection.ltr, child: ListTile(
                title: Text(p['n']),
                subtitle: Text('Rs ${p['b']} → Rs ${p['s']}'),
                trailing: Column(mainAxisSize: MainAxisSize.min, children: [
                  InkWell(
                    child: const Icon(Icons.close, color: Colors.red),
                    onTap: () async {
                      final yes = await showDialog<bool>(
                          context: context,
                          builder: (x) => AlertDialog(
                                title: Text('${p['n']}'),
                                content: Text(t('Remove this product?', 'یہ پروڈکٹ ہٹائیں؟')),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(x, false), child: Text(t('No', 'نہیں'))),
                                  TextButton(onPressed: () => Navigator.pop(x, true), child: Text(t('Yes', 'ہاں'))),
                                ],
                              ));
                      if (yes != true) return;
                      d['p'].remove(p);
                      d['days'][DateTime.now().toIso8601String().substring(0, 10)]?.remove(p['id']);
                      save();
                    }),
                  const SizedBox(height: 8),
                  InkWell(onTap: () => editProduct(p), child: const Icon(Icons.edit, size: 22)),
                ])))),
      FilledButton(onPressed: () => editProduct(), child: Text(t('+ Add product', '+ پروڈکٹ شامل کریں'))),
    ];
  }

  @override
  Widget build(BuildContext context) => Directionality(
      textDirection: ur ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: const Text('🍞 Bakery Hisaab'), actions: [
          TextButton(
              onPressed: () {
                d['ur'] = !ur;
                save();
              },
              child: Text(ur ? 'English' : 'اردو'))
        ]),
        body: sp == null ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(12), children: [profile(), ...body()]),
        bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: [
              NavigationDestination(icon: const Icon(Icons.today), label: t('Daily sales', 'آج کی سیل')),
              NavigationDestination(icon: const Icon(Icons.table_chart), label: t('Month', 'مہینہ')),
              NavigationDestination(icon: const Icon(Icons.bakery_dining), label: t('Products', 'پروڈکٹس')),
            ]),
      ));
}
