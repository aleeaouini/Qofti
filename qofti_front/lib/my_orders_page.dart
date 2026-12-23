import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'api.dart' show baseUrl;
import 'auth.dart';
import 'cart.dart' show fmt;
import 'home_page.dart'
    show kGreen, kDarkGreen, kOrange, kBg, kInk, kMuted, kLine;
import 'login_page.dart';
import 'review_sheet.dart';

void openMyOrders(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const MyOrdersPage()),
  );
}

// ================= Modele + API =================
class MyOrderItem {
  final String name;
  final double qty;
  final int price; // millimes / kg
  MyOrderItem(this.name, this.qty, this.price);

  factory MyOrderItem.fromJson(Map<String, dynamic> j) => MyOrderItem(
        j['name'] as String,
        (j['qty'] as num).toDouble(),
        (j['price'] as num).toInt(),
      );

  int get total => (price * qty).round();
}

class MyOrder {
  final int id;
  final String status;
  final String slot;
  final String address;
  final int subtotal, discount, delivery, total;
  final String? promo;
  final DateTime createdAt;
  final List<MyOrderItem> items;
  final int? rating; // null = pas encore noté

  MyOrder({
    required this.id,
    required this.status,
    required this.slot,
    required this.address,
    required this.subtotal,
    required this.discount,
    required this.delivery,
    required this.total,
    required this.promo,
    required this.createdAt,
    required this.items,
    this.rating,
  });

  factory MyOrder.fromJson(Map<String, dynamic> j) => MyOrder(
        id: j['id'] as int,
        status: j['status'] as String,
        slot: (j['delivery_slot'] as String?) ?? '',
        address: (j['address'] as String?) ?? '',
        subtotal: (j['subtotal_millimes'] as num).toInt(),
        discount: (j['discount_millimes'] as num?)?.toInt() ?? 0,
        delivery: (j['delivery_fee_millimes'] as num).toInt(),
        total: (j['total_millimes'] as num).toInt(),
        promo: j['promo_code'] as String?,
        createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
        items: ((j['items'] as List?) ?? [])
            .map((e) => MyOrderItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        rating: (j['rating'] as num?)?.toInt(),
      );
}

Future<List<MyOrder>> fetchMyOrders() async {
  final r = await http.get(
    Uri.parse('$baseUrl/orders/mine'),
    headers: {'Authorization': 'Bearer ${authToken.value}'},
  );
  if (r.statusCode == 401) {
    await logout();
    throw Exception('Session expirée, reconnectez-vous');
  }
  if (r.statusCode != 200) throw Exception('Erreur serveur');
  return (jsonDecode(r.body) as List)
      .map((e) => MyOrder.fromJson(e as Map<String, dynamic>))
      .toList();
}

// ================= Helpers =================
const _steps = ['received', 'accepted', 'preparing', 'delivering', 'delivered'];
const _stepLabels = [
  'Commande reçue',
  'Acceptée',
  'En préparation',
  'En route',
  'Livrée',
];
const _slotLabels = {
  'morning': 'Sbeh (8h - 12h)',
  'afternoon': '3chiya (12h - 17h)',
  'evening': 'Layl (17h - 21h)',
};

({String label, Color bg, Color fg}) _style(String s) => switch (s) {
      'received' => (
          label: 'Reçue',
          bg: const Color(0xFFFFF3DD),
          fg: const Color(0xFF92580A)
        ),
      'accepted' => (
          label: 'Acceptée',
          bg: const Color(0xFFE3F1E4),
          fg: kDarkGreen
        ),
      'preparing' => (
          label: 'En préparation',
          bg: const Color(0xFFFFEBDD),
          fg: const Color(0xFFC2410C)
        ),
      'delivering' => (
          label: 'En route 🛵',
          bg: kOrange,
          fg: Colors.white
        ),
      'delivered' => (label: 'Livrée', bg: kGreen, fg: Colors.white),
      'cancelled' => (
          label: 'Annulée',
          bg: const Color(0xFFFBE0D9),
          fg: const Color(0xFFC0392B)
        ),
      _ => (label: s, bg: kLine, fg: kInk),
    };

String _two(int n) => n.toString().padLeft(2, '0');
String _date(DateTime d) =>
    '${_two(d.day)}/${_two(d.month)}/${d.year} · ${_two(d.hour)}h${_two(d.minute)}';
String _qty(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

// ================= Page =================
class MyOrdersPage extends StatefulWidget {
  const MyOrdersPage({super.key});
  @override
  State<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends State<MyOrdersPage> {
  List<MyOrder>? orders;
  String? error;
  bool loading = false;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _load();
    // le statut change cote admin: on rafraichit sans clignoter
    timer = Timer.periodic(const Duration(seconds: 30), (_) => _load(silent: true));
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!isLoggedIn) return;
    if (!silent) setState(() => loading = true);
    try {
      final o = await fetchMyOrders();
      if (!mounted) return;
      setState(() {
        orders = o;
        error = null;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        if (!silent || orders == null) {
          error = e.toString().replaceFirst('Exception: ', '');
        }
      });
    }
  }

  Future<void> _login() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    if (ok == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: ValueListenableBuilder<String?>(
                valueListenable: authToken,
                builder: (_, token, __) => token == null ? _loggedOut() : _body(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: kLine),
                ),
                child: const Icon(Icons.arrow_back, size: 20, color: kInk),
              ),
            ),
            Expanded(
              child: Center(
                child: Text('Mes commandes',
                    style: GoogleFonts.poppins(
                        fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
              ),
            ),
            const SizedBox(width: 42),
          ],
        ),
      );

  Widget _center(String emoji, String title, String sub,
      {String? button, VoidCallback? onTap}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 56)),
            const SizedBox(height: 10),
            Text(title,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
            const SizedBox(height: 4),
            Text(sub,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 12.5, color: kMuted)),
            if (button != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: kGreen),
                onPressed: onTap,
                child: Text(button),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _loggedOut() => _center(
        '🔐',
        'Connectez-vous',
        'Pour voir vos commandes et suivre leur livraison',
        button: 'Se connecter',
        onTap: _login,
      );

  Widget _body() {
    if (loading && orders == null) {
      return const Center(child: CircularProgressIndicator(color: kGreen));
    }
    if (error != null && orders == null) {
      return _center('📡', 'Chargement impossible', error!,
          button: 'Réessayer', onTap: _load);
    }
    final list = orders ?? [];
    if (list.isEmpty) {
      return _center('🧺', 'Aucune commande',
          'Vos commandes apparaîtront ici',
          button: 'Voir les produits', onTap: () => Navigator.pop(context));
    }
    return RefreshIndicator(
      color: kGreen,
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: list.length,
        itemBuilder: (_, i) => _OrderCard(
          key: ValueKey(list[i].id),
          o: list[i],
          onReviewed: _load,
          startOpen: i == 0 &&
              !{'delivered', 'cancelled'}.contains(list[i].status),
        ),
      ),
    );
  }
}

// ================= Carte commande =================
class _OrderCard extends StatefulWidget {
  final MyOrder o;
  final bool startOpen;
  final Future<void> Function() onReviewed;
  const _OrderCard({
    super.key,
    required this.o,
    required this.onReviewed,
    this.startOpen = false,
  });
  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  late bool open = widget.startOpen;

  MyOrder get o => widget.o;

  Future<void> _review() async {
    final ok = await showReviewSheet(context, o.id);
    if (ok) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Merci pour votre avis 🙏')),
      );
      await widget.onReviewed();
    }
  }

  // Bloc avis: bouton "Évaluer" ou étoiles déjà données
  Widget _reviewBlock() {
    if (o.status != 'delivered') return const SizedBox.shrink();
    if (o.rating == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: SizedBox(
          width: double.infinity,
          height: 42,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: kOrange,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _review,
            icon: const Icon(Icons.star_rounded, size: 20),
            label: Text('Évaluer cette commande',
                style: GoogleFonts.poppins(
                    fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(children: [
        Text('Votre avis : ',
            style: GoogleFonts.poppins(fontSize: 12, color: kMuted)),
        for (var i = 0; i < 5; i++)
          Icon(
            i < o.rating! ? Icons.star_rounded : Icons.star_outline_rounded,
            color: kOrange,
            size: 20,
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = _style(o.status);
    final summary = o.items.map((i) => '${i.name} × ${_qty(i.qty)} kg').join(', ');
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kLine),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => open = !open),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text('Commande #${o.id}',
                        style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: kInk)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: st.bg,
                          borderRadius: BorderRadius.circular(99)),
                      child: Text(st.label,
                          style: GoogleFonts.poppins(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: st.fg)),
                    ),
                  ]),
                  const SizedBox(height: 2),
                  Text(_date(o.createdAt),
                      style: GoogleFonts.poppins(fontSize: 11, color: kMuted)),
                  const SizedBox(height: 8),
                  Text(summary,
                      maxLines: open ? 5 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                          fontSize: 12.5, color: kInk, height: 1.4)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Text('${fmt(o.total)} TND',
                        style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: kGreen)),
                    const Spacer(),
                    Text(open ? 'Masquer' : 'Détails',
                        style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: kGreen)),
                    Icon(open ? Icons.expand_less : Icons.expand_more,
                        size: 18, color: kGreen),
                  ]),
                ],
              ),
            ),
          ),
          // Avis: visible meme quand la carte est fermee
          if (o.status == 'delivered')
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: _reviewBlock(),
            ),
          if (open) ...[
            const Divider(height: 1, color: kLine),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _timeline(),
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: kLine),
                  const SizedBox(height: 12),
                  for (final i in o.items)
                    _line('${i.name} × ${_qty(i.qty)} kg',
                        '${fmt(i.total)} TND'),
                  const SizedBox(height: 6),
                  _line('Sous-total', '${fmt(o.subtotal)} TND', muted: true),
                  if (o.discount > 0)
                    _line('Réduction (${o.promo ?? ''})',
                        '-${fmt(o.discount)} TND',
                        muted: true, color: kGreen),
                  _line('Livraison',
                      o.delivery == 0 ? 'Gratuite' : '${fmt(o.delivery)} TND',
                      muted: true),
                  const SizedBox(height: 10),
                  Text(
                      'Créneau : ${_slotLabels[o.slot] ?? o.slot}\nAdresse : ${o.address}',
                      style: GoogleFonts.poppins(
                          fontSize: 11.5, color: kMuted, height: 1.5)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _line(String l, String v, {bool muted = false, Color? color}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(
            child: Text(l,
                style: GoogleFonts.poppins(
                    fontSize: 12.5, color: muted ? kMuted : kInk)),
          ),
          Text(v,
              style: GoogleFonts.poppins(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: color ?? (muted ? kMuted : kInk))),
        ]),
      );

  Widget _timeline() {
    if (o.status == 'cancelled') {
      return Row(children: [
        const Icon(Icons.cancel_outlined, color: Color(0xFFC0392B), size: 20),
        const SizedBox(width: 8),
        Text('Commande annulée',
            style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFC0392B))),
      ]);
    }
    final cur = _steps.indexOf(o.status);
    return Column(
      children: List.generate(_steps.length, (i) {
        final done = i <= cur;
        final isCur = i == cur;
        final last = i == _steps.length - 1;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: done ? kGreen : kLine,
                  shape: BoxShape.circle,
                ),
                child: done
                    ? const Icon(Icons.check, size: 13, color: Colors.white)
                    : null,
              ),
              if (!last)
                Container(
                    width: 2, height: 18, color: i < cur ? kGreen : kLine),
            ]),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Text(_stepLabels[i],
                  style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: isCur ? FontWeight.w700 : FontWeight.w500,
                      color: done ? kInk : kMuted)),
            ),
          ],
        );
      }),
    );
  }
}