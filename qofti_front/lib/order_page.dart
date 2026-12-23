import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'cart.dart';
import 'api.dart';
import 'auth.dart';
import 'my_orders_page.dart';
import 'addresses.dart';
import 'address_picker.dart';
import 'home_page.dart'
    show kGreen, kDarkGreen, kOrange, kBg, kInk, kMuted, kLine;


const _kSoftGreen = Color(0xFFE3F1E4);


class OrderPage extends StatefulWidget {
  const OrderPage({super.key});
  @override
  State<OrderPage> createState() => _OrderPageState();
}


class _OrderPageState extends State<OrderPage> {
  final _formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final noteCtrl = TextEditingController();


  static const slots = [
    ('morning', 'Sbeh', '8h - 12h', Icons.wb_twilight),
    ('afternoon', '3chiya', '12h - 17h', Icons.wb_sunny_outlined),
    ('evening', 'Layl', '17h - 21h', Icons.nights_stay_outlined),
  ];
  String slot = 'afternoon';
  bool submitting = false;
  int? addressId; 


  @override
  void initState() {
    super.initState();
    phoneCtrl.text = userPhone ?? '';
    nameCtrl.text = userName.value ?? '';
    _loadAddresses();
  }


  Future<void> _loadAddresses() async {
    try {
      await loadAddresses();
    } catch (e) {
      if (mounted) _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  void dispose() {
    nameCtrl.dispose();
    phoneCtrl.dispose();
    noteCtrl.dispose();
    super.dispose();
  }

  Map<String, dynamic> buildPayload() => {
        'name': nameCtrl.text.trim(),
        'phone': phoneCtrl.text.replaceAll(RegExp(r'\s|\+216'), ''),
        'address_id': chosenAddress(addressId)?.id,
        'delivery_slot': slot,
        'note': noteCtrl.text.trim(),
        'payment_method': 'cash',
        'promo_code': promoCode.value,
        'items': cart.value.values
            .map((i) => {'product_id': i.product.id, 'quantity': i.qty})
            .toList(),
      };


  Future<void> submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (chosenAddress(addressId) == null) {
      _snack('Ajoutez une adresse de livraison');
      return;
    }
    setState(() => submitting = true);
    try {
      final res = await createOrder(buildPayload());
      final total = fmt(res['total_millimes'] as int);
      final id = res['order_id'] as int;
      clearCart();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => OrderSuccessPage(total: total, orderId: id)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => submitting = false);
      _snack(e.toString().replaceFirst('Exception: ', ''));
    }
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
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  children: [
                    _title('Informations de livraison'),
                    _field(nameCtrl, 'Nom complet', Icons.person_outline,
                        validator: (v) => (v == null || v.trim().length < 2)
                            ? 'Entrez votre nom'
                            : null),
                    _field(phoneCtrl, 'Téléphone', Icons.phone_outlined,
                        hint: '22 000 000',
                        keyboard: TextInputType.phone,
                        validator: (v) {
                          final d = (v ?? '')
                              .replaceAll(RegExp(r'\s|\+216'), '');
                          return RegExp(r'^\d{8}$').hasMatch(d)
                              ? null
                              : 'Numéro invalide (8 chiffres)';
                        }),
                    AddressPicker(
                      selectedId: addressId,
                      onSelect: (id) => setState(() => addressId = id),
                    ),
                    const SizedBox(height: 14),
                    _title('Créneau de livraison'),
                    _slotPicker(),
                    const SizedBox(height: 18),
                    _title('Paiement'),
                    _payment(),
                    const SizedBox(height: 18),
                    _title('Note pour le livreur (optionnel)'),
                    _field(noteCtrl, 'Ex : sonner 2 fois',
                        Icons.edit_note_outlined,
                        lines: 2),
                    const SizedBox(height: 6),
                    _summary(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: const BoxDecoration(
          color: kBg,
          border: Border(top: BorderSide(color: kLine)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: kGreen,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: submitting ? null : submit,
              child: submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white))
                  : Text('Confirmer · ${fmt(cartTotal())} TND',
                      style: GoogleFonts.poppins(
                          fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ),
    );
  }


  // ---------- Barre du haut ----------
  Widget _topBar() {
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
              child: Text('Commande',
                  style: GoogleFonts.poppins(
                      fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
            ),
          ),
          const SizedBox(width: 42),
        ],
      ),
    );
  }


  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(t,
            style: GoogleFonts.poppins(
                fontSize: 14, fontWeight: FontWeight.w700, color: kInk)),
      );


  // ---------- Champ texte ----------
  Widget _field(
    TextEditingController c,
    String label,
    IconData icon, {
    String? hint,
    int lines = 1,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) {
    OutlineInputBorder b(Color col) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: col));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: c,
        keyboardType: keyboard,
        minLines: lines,
        maxLines: lines,
        validator: validator,
        style: GoogleFonts.poppins(fontSize: 13),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: GoogleFonts.poppins(fontSize: 13, color: kMuted),
          hintStyle: GoogleFonts.poppins(fontSize: 13, color: kMuted),
          prefixIcon: Icon(icon, color: kMuted, size: 20),
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          enabledBorder: b(kLine),
          focusedBorder: b(kGreen),
          errorBorder: b(Colors.red),
          focusedErrorBorder: b(Colors.red),
        ),
      ),
    );
  }


  // ---------- Créneaux ----------
  Widget _slotPicker() {
    return Row(
      children: List.generate(slots.length, (i) {
        final s = slots[i];
        final on = slot == s.$1;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => slot = s.$1),
            child: Container(
              margin: EdgeInsets.only(right: i == slots.length - 1 ? 0 : 8),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: on ? kGreen : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: on ? kGreen : kLine),
              ),
              child: Column(children: [
                Icon(s.$4, size: 20, color: on ? Colors.white : kDarkGreen),
                const SizedBox(height: 4),
                Text(s.$2,
                    style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: on ? Colors.white : kInk)),
                Text(s.$3,
                    style: GoogleFonts.poppins(
                        fontSize: 10,
                        color: on ? Colors.white70 : kMuted)),
              ]),
            ),
          ),
        );
      }),
    );
  }


  // ---------- Paiement ----------
  Widget _payment() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _kSoftGreen,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kGreen),
          ),
          child: Row(children: [
            const Icon(Icons.payments_outlined, color: kDarkGreen),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cash à la livraison',
                      style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: kInk)),
                  Text('Vous payez au livreur à la réception',
                      style: GoogleFonts.poppins(
                          fontSize: 11, color: kMuted)),
                ],
              ),
            ),
            const Icon(Icons.check_circle, color: kGreen),
          ]),
        ),
        const SizedBox(height: 8),
        Opacity(
          opacity: 0.55,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kLine),
            ),
            child: Row(children: [
              const Icon(Icons.credit_card_outlined, color: kMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Carte / D17 / Flouci',
                    style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: kInk)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                    color: kOrange, borderRadius: BorderRadius.circular(99)),
                child: Text('Bientôt',
                    style: GoogleFonts.poppins(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.white)),
              ),
            ]),
          ),
        ),
      ],
    );
  }


  // ---------- Récapitulatif ----------
  Widget _summary() {
    Widget row(String l, String v, {bool big = false, Color? color}) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l,
                  style: GoogleFonts.poppins(
                      fontSize: big ? 16 : 13,
                      fontWeight: big ? FontWeight.w700 : FontWeight.w500,
                      color: big ? kInk : kMuted)),
              Text(v,
                  style: GoogleFonts.poppins(
                      fontSize: big ? 19 : 13,
                      fontWeight: big ? FontWeight.w800 : FontWeight.w700,
                      color: color ?? kInk)),
            ],
          ),
        );


    final delivery = cartDelivery();
    final discount = cartDiscount();
    final count = cart.value.length;
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kLine),
      ),
      child: Column(
        children: [
          row('Articles', '$count'),
          row('Sous-total', '${fmt(cartSubtotal())} TND'),
          if (discount > 0)
            row('Réduction (promoCode.value)','-{fmt(discount)} TND',
                color: kGreen),
          row('Livraison',
              delivery == 0 ? 'Gratuite' : '${fmt(delivery)} TND',
              color: delivery == 0 ? kGreen : null),
          const Divider(height: 20, color: kLine),
          row('Total à payer', '${fmt(cartTotal())} TND',
              big: true, color: kGreen),
        ],
      ),
    );
  }
}


// ================= Écran succès =================
class OrderSuccessPage extends StatelessWidget {
  final String total;
  final int orderId;
  const OrderSuccessPage(
      {super.key, required this.total, required this.orderId});


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                    color: _kSoftGreen, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded,
                    size: 56, color: kGreen),
              ),
              const SizedBox(height: 20),
              Text('Commande confirmée !',
                  style: GoogleFonts.poppins(
                      fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kGreen,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () =>
                      Navigator.of(context).popUntil((r) => r.isFirst),
                  child: Text("Retour à l'accueil",
                      style: GoogleFonts.poppins(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
                            const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  final nav = Navigator.of(context);
                  nav.popUntil((r) => r.isFirst);
                  nav.push(MaterialPageRoute(
                      builder: (_) => const MyOrdersPage()));
                },
                child: Text('Suivre ma commande',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700, color: kDarkGreen)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


