import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'cart.dart';
import 'api.dart';
import 'order_page.dart';
import 'auth.dart';
import 'login_page.dart';
import 'home_page.dart'
    show kGreen, kDarkGreen, kOrange, kBg, kInk, kMuted, kLine, emojiFor;

const _kSoftGreen = Color(0xFFE3F1E4);

class CartPage extends StatefulWidget {
  const CartPage({super.key});
  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final promoCtrl = TextEditingController();
  String? promoError;

  @override
  void dispose() {
    promoCtrl.dispose();
    super.dispose();
  }

    bool checking = false;

  Future<void> onApply() async {
    final code = promoCtrl.text.trim().toUpperCase();
    if (code.isEmpty) return;
    setState(() {
      checking = true;
      promoError = null;
    });
    try {
      final pct = await checkPromo(code, cartSubtotal());
      setPromo(code, pct);
      promoCtrl.clear();
    } catch (e) {
      if (mounted) {
        setState(() => promoError = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([cart, promoCode]),
      builder: (context, _) {
        final items = cart.value.values.toList();
        return Scaffold(
          backgroundColor: kBg,
          body: SafeArea(
            child: Column(
              children: [
                _topBar(items.length),
                Expanded(
                  child: items.isEmpty
                      ? _empty()
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                          children: [
                            ...items.map((i) => _ItemTile(item: i)),
                            const SizedBox(height: 6),
                            _promoBox(),
                            const SizedBox(height: 16),
                            _totals(),
                          ],
                        ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: items.isEmpty ? null : _bottomButtons(),
        );
      },
    );
  }

  // ---------- Barre du haut ----------
  Widget _topBar(int count) {
    return Padding(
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
              child: Text('Mon Panier',
                  style: GoogleFonts.poppins(
                      fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
            ),
          ),
          SizedBox(
            width: 64,
            child: Text(
              count == 0 ? '' : '$count article${count > 1 ? 's' : ''}',
              textAlign: TextAlign.right,
              style: GoogleFonts.poppins(
                  fontSize: 11, fontWeight: FontWeight.w500, color: kMuted),
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Panier vide ----------
  Widget _empty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🧺', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 10),
          Text('Votre panier est vide',
              style: GoogleFonts.poppins(
                  fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 4),
          Text('Ajoutez des fruits et légumes frais',
              style: GoogleFonts.poppins(fontSize: 13, color: kMuted)),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kGreen),
            onPressed: () => Navigator.pop(context),
            child: const Text('Voir les produits'),
          ),
        ],
      ),
    );
  }

  // ---------- Code promo ----------
  Widget _promoBox() {
    final active = promoCode.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Code promo',
            style: GoogleFonts.poppins(
                fontSize: 12, fontWeight: FontWeight.w700, color: kInk)),
        const SizedBox(height: 6),
        if (active != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: _kSoftGreen,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(children: [
              const Icon(Icons.local_offer_outlined,
                  size: 18, color: kDarkGreen),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                    '$active appliqué (-$promoPercent%)',
                    style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: kDarkGreen)),
              ),
              GestureDetector(
                onTap: removePromo,
                child: const Icon(Icons.close, size: 18, color: kDarkGreen),
              ),
            ]),
          )
        else
          Row(children: [
            Expanded(
              child: TextField(
                controller: promoCtrl,
                textCapitalization: TextCapitalization.characters,
                onSubmitted: (_) => onApply(),
                style: GoogleFonts.poppins(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Ex : JEDAIDA10',
                  hintStyle: GoogleFonts.poppins(fontSize: 13, color: kMuted),
                  errorText: promoError,
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 14),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: kLine)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: kGreen)),
                  errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Colors.red)),
                  focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Colors.red)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _kSoftGreen,
                  foregroundColor: kDarkGreen,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: checking ? null : onApply,
                child: Text('Appliquer',
                    style: GoogleFonts.poppins(
                        fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
      ],
    );
  }

  // ---------- Totaux ----------
  Widget _totals() {
    Widget row(String l, String v,
            {bool big = false, Color? color, Color? labelColor}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l,
                  style: GoogleFonts.poppins(
                      fontSize: big ? 17 : 13,
                      fontWeight: big ? FontWeight.w700 : FontWeight.w500,
                      color: labelColor ?? (big ? kInk : kMuted))),
              Text(v,
                  style: GoogleFonts.poppins(
                      fontSize: big ? 20 : 13,
                      fontWeight: big ? FontWeight.w800 : FontWeight.w700,
                      color: color ?? kInk)),
            ],
          ),
        );

    final delivery = cartDelivery();
    final discount = cartDiscount();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kLine),
      ),
      child: Column(
        children: [
          row('Sous-total', '${fmt(cartSubtotal())} TND'),
          if (discount > 0)
            row('Réduction (${promoCode.value})', '-${fmt(discount)} TND',
                color: kGreen),
          row('Frais de livraison (Jedaida)',
              delivery == 0 ? 'Gratuite' : '${fmt(delivery)} TND',
              color: delivery == 0 ? kGreen : null),
          const Divider(height: 22, color: kLine),
          row('Total', '${fmt(cartTotal())} TND', big: true, color: kGreen),
        ],
      ),
    );
  }

  // ---------- Boutons du bas ----------
  Widget _bottomButtons() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: kBg,
        border: Border(top: BorderSide(color: kLine)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: kGreen,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                                 onPressed: () async {
                  if (!isLoggedIn) {
                    final ok = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginPage()),
                    );
                    if (ok != true || !context.mounted) return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const OrderPage()),
                  );
                },
                child: Text('Passer la commande · ${fmt(cartTotal())} TND',
                    style: GoogleFonts.poppins(
                        fontSize: 14, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _kSoftGreen,
                  foregroundColor: kDarkGreen,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => Navigator.pop(context),
                child: Text('Continuer mes achats',
                    style: GoogleFonts.poppins(
                        fontSize: 14, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= Ligne produit =================
class _ItemTile extends StatelessWidget {
  final CartItem item;
  const _ItemTile({required this.item});

  String _trim(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  String get qtyLabel =>
      item.qty < 1 ? '${(item.qty * 1000).round()} g' : '${_trim(item.qty)} kg';

  @override
  Widget build(BuildContext context) {
    final p = item.product;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kLine),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 76,
              height: 76,
              color: const Color(0xFFEFF3EC),
              child: (p.imageUrl != null && p.imageUrl!.isNotEmpty)
                  ? Image.network(p.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _emoji(p.name))
                  : _emoji(p.name),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(p.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: kInk)),
                    ),
                    GestureDetector(
                      onTap: () => removeFromCart(p.id),
                      child: const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(Icons.delete_outline,
                            size: 18, color: Color(0xFFB4554A)),
                      ),
                    ),
                  ],
                ),
                Text('${p.priceValue} TND/${p.unit}',
                    style: GoogleFonts.poppins(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: kMuted)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text('${fmt(item.totalMillimes)} TND',
                          style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: kGreen)),
                    ),
                    _btn(Icons.remove, const Color(0xFFEFF3EC), kInk,
                        () => changeQty(p.id, -0.5)),
                    SizedBox(
                      width: 52,
                      child: Center(
                        child: Text(qtyLabel,
                            style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: kInk)),
                      ),
                    ),
                    _btn(Icons.add, kGreen, Colors.white,
                        () => changeQty(p.id, 0.5)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emoji(String name) => Center(
      child: Text(emojiFor(name), style: const TextStyle(fontSize: 34)));

  Widget _btn(IconData icon, Color bg, Color fg, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, size: 16, color: fg),
      ),
    );
  }
}