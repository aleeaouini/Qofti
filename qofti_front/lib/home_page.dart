import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'auth.dart';
import 'cart.dart';
import 'cart_page.dart';
import 'login_page.dart';
import 'product_detail_page.dart';
import 'my_orders_page.dart';
import 'address_sheet.dart';
import 'addresses.dart';

const kGreen = Color(0xFF2E7D32);
const kDarkGreen = Color(0xFF14532D);
const kOrange = Color(0xFFF59E0B);
const kBg = Color(0xFFF5F8EF);
const kInk = Color(0xFF1B2B1F);
const kMuted = Color(0xFF6B7A6F);
const kLine = Color(0xFFE3EADF);


String emojiFor(String name) => '🥬';

String _norm(String s) {
  const from = 'àâäéèêëîïôöùûüç';
  const to = 'aaaeeeeiioouuuc';
  var r = s.toLowerCase();
  for (var i = 0; i < from.length; i++) {
    r = r.replaceAll(from[i], to[i]);
  }
  return r.trim();
}

IconData categoryIcon(String name) {
  final n = _norm(name);
  if (n.contains('fruit') || n.contains('ghalla')) return Icons.apple;
  if (n.contains('legume') || n.contains('khodra')) return Icons.eco_outlined;
  if (n.contains('saison')) return Icons.wb_sunny_outlined;
  if (n.contains('promo')) return Icons.local_offer_outlined;
  if (n.contains('herb') || n.contains('a3chab')) return Icons.grass;
  return Icons.category_outlined;
}

void openCart(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const CartPage()),
  );
}

typedef HomeData = ({List<Category> cats, List<Product> prods});

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final searchCtrl = TextEditingController();
  late Future<HomeData> dataF = _load();
  int tab = 0; // 0 = Accueil, 1 = Catégories
  int? selectedCategory;
  String query = '';

  @override
  void initState() {
    super.initState();
    if (isLoggedIn) loadAddresses().catchError((_) {});
  }

  @override
  void dispose() {
    searchCtrl.dispose();
    super.dispose();
  }

  Future<HomeData> _load() async {
    final (cats, prods) = await (fetchCategories(), fetchProducts()).wait;
    return (cats: cats, prods: prods);
  }

  Future<void> _reload() async {
    setState(() => dataF = _load());
    try {
      await dataF;
    } catch (_) {}
  }

  void _clearSearch() {
    searchCtrl.clear();
    setState(() => query = '');
  }

  void _openCategory(int? id) {
    searchCtrl.clear();
    setState(() {
      query = '';
      selectedCategory = id;
      tab = 0;
    });
  }

  List<Product> _filter(List<Product> all) {
    final q = _norm(query);
    return all.where((p) {
      if (selectedCategory != null && p.categoryId != selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return _norm(p.name).contains(q) ||
          _norm(p.description ?? '').contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final t = GoogleFonts.poppinsTextTheme();
    return Theme(
      data: Theme.of(context).copyWith(textTheme: t),
      child: Scaffold(
        backgroundColor: kBg,
        body: SafeArea(
          child: FutureBuilder<HomeData>(
            future: dataF,
            builder: (context, s) {
              return RefreshIndicator(
                color: kGreen,
                onRefresh: _reload,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  children: [
                    _header(),
                    const SizedBox(height: 18),
                    if (s.hasError)
                      _errorView()
                    else if (!s.hasData)
                      const Padding(
                        padding: EdgeInsets.only(top: 80),
                        child: Center(
                            child: CircularProgressIndicator(color: kGreen)),
                      )
                    else if (tab == 0)
                      ..._homeContent(s.data!)
                    else
                      ..._categoriesContent(s.data!),
                  ],
                ),
              );
            },
          ),
        ),
        bottomNavigationBar: _bottomNav(),
      ),
    );
  }

  // ================= Accueil =================
  List<Widget> _homeContent(HomeData d) {
    final searching = query.trim().isNotEmpty;
    final filtering = searching || selectedCategory != null;
    final results = _filter(d.prods);

    return [
      ValueListenableBuilder<String?>(
        valueListenable: userName,
        builder: (_, name, __) {
          final first = (name ?? '').trim().split(' ').first;
          return Text(
            first.isEmpty ? 'Bonjour 👋' : 'Bonjour $first 👋',
            style: GoogleFonts.poppins(
                fontSize: 26, fontWeight: FontWeight.w700, color: kInk),
          );
        },
      ),
      const SizedBox(height: 2),
      Text('Des produits frais récoltés ce matin près de Jedaida.',
          style: GoogleFonts.poppins(fontSize: 13, color: kMuted)),
      const SizedBox(height: 14),
      _search(),
      const SizedBox(height: 16),
      if (!filtering) ...[
        _banner(),
        const SizedBox(height: 20),
      ],
      _sectionTitle('Catégories'),
      const SizedBox(height: 10),
      _categoryChips(d.cats),
      const SizedBox(height: 20),
      if (filtering) ...[
        _resultsHeader(d, results.length),
        const SizedBox(height: 10),
        if (results.isEmpty) _emptyView(searching) else _grid(results),
      ] else ...[
        _sectionTitle('Nos produits'),
        const SizedBox(height: 10),
        if (d.prods.isEmpty)
          Text('Aucun produit disponible pour le moment.',
              style: GoogleFonts.poppins(fontSize: 13, color: kMuted))
        else
          _grid(d.prods),
      ],
    ];
  }

  Widget _resultsHeader(HomeData d, int n) {
    final catName = selectedCategory == null
        ? null
        : d.cats.where((c) => c.id == selectedCategory).firstOrNull?.name;
    final label = query.trim().isNotEmpty
        ? '$n résultat${n > 1 ? 's' : ''} pour « ${query.trim()} »'
        : '${catName ?? 'Produits'} · $n produit${n > 1 ? 's' : ''}';
    return Row(
      children: [
        Expanded(
          child: Text(label,
              style: GoogleFonts.poppins(
                  fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
        ),
        GestureDetector(
          onTap: () {
            _clearSearch();
            setState(() => selectedCategory = null);
          },
          child: Text('Effacer',
              style: GoogleFonts.poppins(
                  fontSize: 13, fontWeight: FontWeight.w600, color: kGreen)),
        ),
      ],
    );
  }

  Widget _emptyView(bool searching) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          const Text('🔍', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 10),
          Text(searching ? 'Aucun résultat' : 'Aucun produit ici',
              style: GoogleFonts.poppins(
                  fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 4),
          Text(
              searching
                  ? 'Essayez un autre mot (ex: tomate, fraise)'
                  : 'Cette catégorie est vide pour le moment',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 12.5, color: kMuted)),
          const SizedBox(height: 14),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
                foregroundColor: kGreen, side: const BorderSide(color: kGreen)),
            onPressed: () {
              _clearSearch();
              setState(() => selectedCategory = null);
            },
            child: const Text('Voir tous les produits'),
          ),
        ],
      ),
    );
  }

  Widget _errorView() {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Column(
        children: [
          const Text('📡', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 10),
          Text('Connexion impossible',
              style: GoogleFonts.poppins(
                  fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
          const SizedBox(height: 4),
          Text('Vérifiez votre connexion internet',
              style: GoogleFonts.poppins(fontSize: 12.5, color: kMuted)),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kGreen),
            onPressed: _reload,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

  // ================= Onglet Catégories =================
  List<Widget> _categoriesContent(HomeData d) {
    int count(int id) => d.prods.where((p) => p.categoryId == id).length;
    return [
      Text('Catégories',
          style: GoogleFonts.poppins(
              fontSize: 26, fontWeight: FontWeight.w700, color: kInk)),
      const SizedBox(height: 2),
      Text('Choisissez ce que vous voulez commander.',
          style: GoogleFonts.poppins(fontSize: 13, color: kMuted)),
      const SizedBox(height: 16),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: d.cats.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
        ),
        itemBuilder: (_, i) {
          final c = d.cats[i];
          final n = count(c.id);
          return GestureDetector(
            onTap: () => _openCategory(c.id),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kLine),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                        color: Color(0xFFDCEBDD), shape: BoxShape.circle),
                    child: Icon(categoryIcon(c.name),
                        color: kDarkGreen, size: 22),
                  ),
                  const Spacer(),
                  Text(c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: kInk)),
                  Text('$n produit${n > 1 ? 's' : ''}',
                      style: GoogleFonts.poppins(fontSize: 11, color: kMuted)),
                ],
              ),
            ),
          );
        },
      ),
    ];
  }

  // ================= Header =================
  Widget _header() {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _openAddress,
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                      color: const Color(0xFFDCEBDD),
                      borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.location_on, color: kDarkGreen),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Livrer à',
                          style: GoogleFonts.poppins(
                              fontSize: 11, color: kMuted)),
                      ValueListenableBuilder<String?>(
                        valueListenable: userAddress,
                        builder: (_, addr, __) {
                          final a = (addr ?? '').trim();
                          return Row(
                            children: [
                              Flexible(
                                child: Text(a.isEmpty ? 'Jedaida' : a,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: kInk)),
                              ),
                              const Icon(Icons.keyboard_arrow_down, size: 20),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _profileButton(),
        const SizedBox(width: 10),
        ValueListenableBuilder<Map<int, CartItem>>(
          valueListenable: cart,
          builder: (_, __, ___) => Badge(
            isLabelVisible: cartCount() > 0,
            backgroundColor: kOrange,
            label: Text('${cartCount()}'),
            child: GestureDetector(
              onTap: () => openCart(context),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kLine)),
                child: const Icon(Icons.shopping_cart_outlined, color: kInk),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------- Adresse de livraison ----------
  Future<void> _openAddress() async {
    if (!isLoggedIn) {
      final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
      if (ok != true) return;
    }
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const AddressesSheet(),
    );
  }

  // ---------- Profil ----------
  Widget _profileButton() {
    return ListenableBuilder(
      listenable: Listenable.merge([authToken, userName]),
      builder: (context, _) {
        if (!isLoggedIn) {
          return GestureDetector(
            onTap: () async {
              final ok = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
              if (ok == true && context.mounted) _openProfile(context);
            },
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                  color: const Color(0xFFDCEBDD),
                  borderRadius: BorderRadius.circular(16)),
              alignment: Alignment.center,
              child: Text('Connexion',
                  style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: kDarkGreen)),
            ),
          );
        }
        final name = (userName.value ?? '').trim();
        final initial =
            name.isEmpty ? '👤' : name.characters.first.toUpperCase();
        return GestureDetector(
          onTap: () => _openProfile(context),
          child: Container(
            width: 44,
            height: 44,
            decoration:
                const BoxDecoration(color: kGreen, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(initial,
                style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
        );
      },
    );
  }

  void _openProfile(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(hasName ? userName.value! : 'Mon compte',
                  style: GoogleFonts.poppins(
                      fontSize: 20, fontWeight: FontWeight.w800, color: kInk)),
              const SizedBox(height: 2),
              Text('+216 ${userPhone ?? ''}',
                  style: GoogleFonts.poppins(fontSize: 13, color: kMuted)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kDarkGreen,
                    side: const BorderSide(color: kLine),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.pop(sheetCtx);
                    openMyOrders(context);
                  },
                  icon: const Icon(Icons.receipt_long, size: 18),
                  label: Text('Mes commandes',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFBE0D9),
                    foregroundColor: const Color(0xFFC0392B),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    Navigator.pop(sheetCtx);
                    await logout();
                  },
                  icon: const Icon(Icons.logout, size: 18),
                  label: Text('Déconnexion',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Recherche ----------
  Widget _search() {
    return TextField(
      controller: searchCtrl,
      onChanged: (v) => setState(() => query = v),
      textInputAction: TextInputAction.search,
      style: GoogleFonts.poppins(fontSize: 13),
      decoration: InputDecoration(
        hintText: 'Rechercher tomates, oranges, fraises...',
        hintStyle: GoogleFonts.poppins(fontSize: 13, color: kMuted),
        prefixIcon: const Icon(Icons.search, color: kInk),
        suffixIcon: query.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 18, color: kMuted),
                onPressed: _clearSearch,
              ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: kLine)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: kGreen)),
      ),
    );
  }

  // ---------- Bannière ----------
  Widget _banner() {
    return Container(
      height: 140,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [kDarkGreen, Color(0xFF1F7A35)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: kOrange, borderRadius: BorderRadius.circular(99)),
            child: Text('Offre du jour · -20%',
                style: GoogleFonts.poppins(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ),
          const Spacer(),
          Text('Panier Fraîcheur\nde Jedaida',
              style: GoogleFonts.poppins(
                  fontSize: 19,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: Colors.white)),
          const SizedBox(height: 4),
          Text('Livraison offerte dès 25.000 TND d\'achat',
              style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white)),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title,
      style: GoogleFonts.poppins(
          fontSize: 18, fontWeight: FontWeight.w700, color: kInk));

  // ---------- Chips catégories (grandes cartes) ----------
  Widget _categoryChips(List<Category> cats) {
    Widget chip(String label, IconData icon, bool on, VoidCallback onTap) {
      return GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 112,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: on ? const Color(0xFFDCEBDD) : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: on ? kGreen : kLine, width: on ? 1.5 : 1),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: on ? kGreen : const Color(0xFFDCEBDD),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon,
                    size: 28, color: on ? Colors.white : kDarkGreen),
              ),
              const SizedBox(height: 10),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: kInk)),
            ],
          ),
        ),
      );
    }

    return SizedBox(
      height: 124,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          chip('Tout', Icons.apps, selectedCategory == null, () {
            setState(() => selectedCategory = null);
          }),
          for (final c in cats) ...[
            const SizedBox(width: 10),
            chip(c.name, categoryIcon(c.name), selectedCategory == c.id, () {
              setState(() =>
                  selectedCategory = selectedCategory == c.id ? null : c.id);
            }),
          ],
        ],
      ),
    );
  }

  Widget _grid(List<Product> list) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: list.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.74,
      ),
      itemBuilder: (_, i) => ProductCard(product: list[i]),
    );
  }

  // ---------- Navigation ----------
  Widget _bottomNav() {
    return NavigationBar(
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFDCEBDD),
      selectedIndex: tab,
      onDestinationSelected: (i) {
        if (i == 2) {
          openCart(context);
        } else if (i == 3) {
          openMyOrders(context);
        } else {
          setState(() => tab = i);
        }
      },
      destinations: [
        const NavigationDestination(icon: Icon(Icons.home), label: 'Accueil'),
        const NavigationDestination(
            icon: Icon(Icons.grid_view), label: 'Catégories'),
        NavigationDestination(
          icon: ValueListenableBuilder<Map<int, CartItem>>(
            valueListenable: cart,
            builder: (_, __, ___) => Badge(
              isLabelVisible: cartCount() > 0,
              backgroundColor: kOrange,
              label: Text('${cartCount()}'),
              child: const Icon(Icons.shopping_cart),
            ),
          ),
          label: 'Panier',
        ),
        const NavigationDestination(
            icon: Icon(Icons.receipt_long), label: 'Commandes'),
      ],
    );
  }
}

// ================= Carte produit =================
class ProductCard extends StatelessWidget {
  final Product product;
  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final p = product;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProductDetailPage(product: p)),
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: const Color(0xFFEFF3EC),
                      child: (p.imageUrl != null && p.imageUrl!.isNotEmpty)
                          ? Image.network(
                              p.imageUrl!,
                              fit: BoxFit.cover,
                              loadingBuilder: (_, child, progress) =>
                                  progress == null ? child : _placeholder(),
                              errorBuilder: (_, __, ___) => _placeholder(),
                            )
                          : _placeholder(),
                    ),
                    if (p.badge != null && p.badge!.isNotEmpty)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: p.badge == 'Local'
                                ? const Color(0xFFDCEBDD)
                                : kOrange,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(p.badge!,
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: p.badge == 'Local'
                                    ? kDarkGreen
                                    : Colors.white,
                              )),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(p.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                    fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
            if (p.description != null)
              Text(p.description!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: kMuted)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: p.priceValue,
                        style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: kGreen)),
                    TextSpan(
                        text: ' TND/${p.unit}',
                        style: GoogleFonts.poppins(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: kMuted)),
                  ])),
                ),
                GestureDetector(
                  onTap: () {
                    addToCart(p);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${p.name} ajouté au panier'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                        color: kGreen, shape: BoxShape.circle),
                    child:
                        const Icon(Icons.add, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Pas d'image (ou lien casse): icone neutre
  Widget _placeholder() => const Center(
      child: Icon(Icons.eco_outlined, size: 56, color: Color(0xFFB7CDB9)));
}