import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'cart.dart';
import 'home_page.dart' show kGreen, kDarkGreen, kOrange, kBg, kInk, kMuted, kLine, emojiFor;

class ProductDetailPage extends StatefulWidget {
  final Product product;
  const ProductDetailPage({super.key, required this.product});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  static const weights = [0.5, 1.0, 2.0];
  static const weightLabels = ['500 g', '1 kg', '2 kg'];

  double weight = 1;
  int qty = 1;
  bool fav = false;
  late final Future<List<Product>> similar;

  Product get p => widget.product;

  @override
  void initState() {
    super.initState();
    similar = fetchProducts(categoryId: p.categoryId)
        .then((l) => l.where((x) => x.id != p.id).take(2).toList());
  }

  String get total =>
      (p.priceMillimes * weight * qty / 1000).toStringAsFixed(3);

  void addAndClose() {
    addToCart(p, weight * qty);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${p.name} zedtou lel panier'),
      duration: const Duration(seconds: 1),
    ));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _topBar(),
            const SizedBox(height: 14),
            _image(),
            const SizedBox(height: 16),
            _titleRow(),
            const SizedBox(height: 10),
            Text(
              p.description ??
                  'Produits frais cueillis chez nos producteurs partenaires de la région de Jedaida.',
              style: GoogleFonts.poppins(
                  fontSize: 13, height: 1.5, color: kMuted),
            ),
            const SizedBox(height: 14),
            _freshCard(),
            const SizedBox(height: 18),
            Text('Choisir le poids',
                style: GoogleFonts.poppins(
                    fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
            const SizedBox(height: 8),
            _weightPicker(),
            const SizedBox(height: 12),
            _quantityCard(),
            const SizedBox(height: 20),
            Text('Produits similaires',
                style: GoogleFonts.poppins(
                    fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
            const SizedBox(height: 10),
            _similar(),
          ],
        ),
      ),
      bottomNavigationBar: _bottomButton(),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback onTap, {Color? color}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: kLine),
        ),
        child: Icon(icon, size: 20, color: color ?? kInk),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        _roundBtn(Icons.arrow_back, () => Navigator.pop(context)),
        Expanded(
          child: Center(
            child: Text('Détail du produit',
                style: GoogleFonts.poppins(
                    fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
          ),
        ),
        _roundBtn(
          fav ? Icons.favorite : Icons.favorite_border,
          () => setState(() => fav = !fav),
          color: kOrange,
        ),
      ],
    );
  }

  Widget _image() {
    return AspectRatio(
      aspectRatio: 1.15,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              color: const Color(0xFFEFF3EC),
              child: (p.imageUrl != null && p.imageUrl!.isNotEmpty)
                  ? Image.network(p.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _emoji(90))
                  : _emoji(90),
            ),
            if (p.badge != null && p.badge!.isNotEmpty)
              Positioned(
                left: 12,
                top: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                      color: kOrange,
                      borderRadius: BorderRadius.circular(99)),
                  child: Text(p.badge!,
                      style: GoogleFonts.poppins(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _emoji(double size) => Center(
      child: Text(emojiFor(p.name), style: TextStyle(fontSize: size)));

  Widget _titleRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name,
                  style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: kInk)),
              const SizedBox(height: 6),
              Row(children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: const Color(0xFFDCEBDD),
                      borderRadius: BorderRadius.circular(99)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.check_circle_outline,
                        size: 13, color: kDarkGreen),
                    const SizedBox(width: 4),
                    Text('En stock',
                        style: GoogleFonts.poppins(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: kDarkGreen)),
                  ]),
                ),
                const SizedBox(width: 8),
                Text('Récolté ce matin',
                    style: GoogleFonts.poppins(
                        fontSize: 11, fontWeight: FontWeight.w500, color: kMuted)),
              ]),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${p.priceValue} TND',
                style: GoogleFonts.poppins(
                    fontSize: 20, fontWeight: FontWeight.w800, color: kGreen)),
            Text('par ${p.unit}',
                style: GoogleFonts.poppins(fontSize: 11, color: kMuted)),
          ],
        ),
      ],
    );
  }

  Widget _freshCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kLine),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
              color: Color(0xFFDCEBDD), shape: BoxShape.circle),
          child: const Icon(Icons.eco_outlined, color: kDarkGreen, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Fraîcheur garantie 24h',
                  style: GoogleFonts.poppins(
                      fontSize: 13, fontWeight: FontWeight.w700, color: kInk)),
              Text('Circuit court · Sans chambre froide prolongée',
                  style: GoogleFonts.poppins(fontSize: 10.5, color: kMuted)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _weightPicker() {
    return Row(
      children: List.generate(weights.length, (i) {
        final on = weight == weights[i];
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => weight = weights[i]),
            child: Container(
              margin: EdgeInsets.only(right: i == weights.length - 1 ? 0 : 8),
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: BoxDecoration(
                color: on ? kGreen : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: on ? kGreen : kLine),
              ),
              child: Center(
                child: Text(weightLabels[i],
                    style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: on ? Colors.white : kInk)),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _quantityCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kLine),
      ),
      child: Row(children: [
        Text('Quantité',
            style: GoogleFonts.poppins(
                fontSize: 14, fontWeight: FontWeight.w700, color: kInk)),
        const Spacer(),
        _stepBtn(Icons.remove, const Color(0xFFEFF3EC), kInk,
            () => setState(() => qty = qty > 1 ? qty - 1 : 1)),
        SizedBox(
          width: 44,
          child: Center(
            child: Text('$qty',
                style: GoogleFonts.poppins(
                    fontSize: 16, fontWeight: FontWeight.w600, color: kInk)),
          ),
        ),
        _stepBtn(Icons.add, kGreen, Colors.white,
            () => setState(() => qty++)),
      ]),
    );
  }

  Widget _stepBtn(IconData icon, Color bg, Color fg, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, size: 18, color: fg),
      ),
    );
  }

  Widget _similar() {
    return FutureBuilder<List<Product>>(
      future: similar,
      builder: (c, s) {
        if (!s.hasData || s.data!.isEmpty) return const SizedBox.shrink();
        return Row(
          children: List.generate(s.data!.length, (i) {
            final o = s.data![i];
            return Expanded(
              child: GestureDetector(
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ProductDetailPage(product: o)),
                ),
                child: Container(
                  margin: EdgeInsets.only(right: i == s.data!.length - 1 ? 0 : 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: kLine),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AspectRatio(
                        aspectRatio: 1.3,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            color: const Color(0xFFEFF3EC),
                            child: (o.imageUrl != null && o.imageUrl!.isNotEmpty)
                                ? Image.network(o.imageUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Center(
                                        child: Text(emojiFor(o.name),
                                            style: const TextStyle(fontSize: 40))))
                                : Center(
                                    child: Text(emojiFor(o.name),
                                        style: const TextStyle(fontSize: 40))),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(o.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: kInk)),
                      const SizedBox(height: 4),
                      Row(children: [
                        Expanded(
                          child: Text('${o.priceValue} TND',
                              style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: kGreen)),
                        ),
                        GestureDetector(
                          onTap: () {
                            addToCart(o);
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text('${o.name} zedtou lel panier'),
                              duration: const Duration(seconds: 1),
                            ));
                          },
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                                color: kGreen, shape: BoxShape.circle),
                            child: const Icon(Icons.add,
                                size: 18, color: Colors.white),
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _bottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: const BoxDecoration(
        color: kBg,
        border: Border(top: BorderSide(color: kLine)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 52,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: kGreen,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: addAndClose,
            icon: const Icon(Icons.shopping_bag_outlined, size: 20),
            label: Text('Ajouter au panier · $total TND',
                style: GoogleFonts.poppins(
                    fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ),
      ),
    );
  }
}