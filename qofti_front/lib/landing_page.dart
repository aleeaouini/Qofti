import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_page.dart'
    show HomePage, kGreen, kDarkGreen, kOrange, kBg, kInk, kMuted;

class _Slide {
  final IconData icon;
  final String title;
  final String text;
  const _Slide(this.icon, this.title, this.text);
}

const _slides = [
  _Slide(Icons.eco_rounded, 'Khodra w fawakeh taza',
      'Produits récoltés ce matin chez les producteurs de Jedaida.'),
  _Slide(Icons.delivery_dining_rounded, 'Livraison fi Jedaida',
      'Tkhayyer el créneau (Sbeh, 3chiya wala Layl) w nejiw lel bab.'),
  _Slide(Icons.payments_outlined, 'Cash 3al bab',
      'Tkhalles ki testelem commandtek. Bla carte, bla tqala9.'),
];

class LandingPage extends StatefulWidget {
  const LandingPage({super.key});
  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> {
  final _ctrl = PageController();
  int _i = 0;

  bool get _last => _i == _slides.length - 1;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seen_landing', true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomePage()),
    );
  }

  void _next() {
    if (_last) {
      _finish();
    } else {
      _ctrl.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextButton(
                  onPressed: _last ? null : _finish,
                  child: Text(_last ? '' : 'Passer',
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600, color: kMuted)),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _ctrl,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (_, i) {
                  final s = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 160,
                          height: 160,
                          decoration: const BoxDecoration(
                              color: Color(0xFFDCEBDD),
                              shape: BoxShape.circle),
                          child: Icon(s.icon, size: 80, color: kDarkGreen),
                        ),
                        const SizedBox(height: 36),
                        Text(s.title,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: kInk)),
                        const SizedBox(height: 10),
                        Text(s.text,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                                fontSize: 14, height: 1.5, color: kMuted)),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (i) {
                final on = i == _i;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: on ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: on ? kOrange : const Color(0xFFD5DDD0),
                    borderRadius: BorderRadius.circular(99),
                  ),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kGreen,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _next,
                  child: Text(_last ? 'Commencer' : 'Suivant',
                      style: GoogleFonts.poppins(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}