import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'home_page.dart' show HomePage, kGreen, kDarkGreen, kOrange;
import 'landing_page.dart';

// Same cream as the logo background. If you see a faint rectangle
// around the logo, adjust this value slightly.
const kSplashBg = Color(0xFFF7F5E4);

class SplashPage extends StatefulWidget {
  final bool seenLanding;
  const SplashPage({super.key, required this.seenLanding});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );

  // logo: fade + gentle scale
  late final Animation<double> _logoFade = CurvedAnimation(
      parent: _c, curve: const Interval(0.0, 0.45, curve: Curves.easeOut));
  late final Animation<double> _logoScale = Tween(begin: 0.85, end: 1.0)
      .animate(CurvedAnimation(
          parent: _c, curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack)));

  // tagline: fade + slide up
  late final Animation<double> _tagFade = CurvedAnimation(
      parent: _c, curve: const Interval(0.5, 0.85, curve: Curves.easeOut));
  late final Animation<Offset> _tagSlide = Tween(
          begin: const Offset(0, 0.4), end: Offset.zero)
      .animate(CurvedAnimation(
          parent: _c, curve: const Interval(0.5, 0.85, curve: Curves.easeOut)));

  // loader + footer
  late final Animation<double> _footFade = CurvedAnimation(
      parent: _c, curve: const Interval(0.7, 1.0, curve: Curves.easeOut));

  Timer? _t;

  @override
  void initState() {
    super.initState();
    _c.forward();
    _t = Timer(const Duration(milliseconds: 2800), _next);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // load the logo before the animation so it doesn't pop in
    precacheImage(const AssetImage('assets/images/logo_qofti.jpeg'), context);
  }

  void _next() {
    if (!mounted) return;
    final page = widget.seenLanding ? const HomePage() : const LandingPage();
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final logoSize = (w * 0.72).clamp(220.0, 340.0);

    return Scaffold(
      backgroundColor: kSplashBg,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 3),
            FadeTransition(
              opacity: _logoFade,
              child: ScaleTransition(
                scale: _logoScale,
                child: Image.asset(
                  'assets/images/logo_qofti.jpeg',
                  width: logoSize,
                  height: logoSize,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.eco_rounded, size: 120, color: kGreen),
                ),
              ),
            ),
            SlideTransition(
              position: _tagSlide,
              child: FadeTransition(
                opacity: _tagFade,
                child: Column(children: [
                  Text('Khodra w fawakeh taza',
                      style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: kDarkGreen)),
                  const SizedBox(height: 2),
                  Text('men Jedaida lel bab dyarek',
                      style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          color: kDarkGreen.withOpacity(0.6))),
                ]),
              ),
            ),
            const Spacer(flex: 2),
            FadeTransition(
              opacity: _footFade,
              child: Column(children: [
                const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: kOrange),
                ),
                const SizedBox(height: 18),
                Text('Jedaida · Tunisie',
                    style: GoogleFonts.poppins(
                        fontSize: 11,
                        letterSpacing: 1.2,
                        color: kDarkGreen.withOpacity(0.45))),
              ]),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}