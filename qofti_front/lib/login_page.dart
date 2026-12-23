import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'api.dart';
import 'auth.dart';
import 'home_page.dart' show kGreen, kDarkGreen, kBg, kInk, kMuted, kLine;
import 'map_picker_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final phoneCtrl = TextEditingController();
  final codeCtrl = TextEditingController();
  final firstCtrl = TextEditingController();
  final lastCtrl = TextEditingController();
  final addressCtrl = TextEditingController();
  LatLng? pos;
  bool codeSent = false;
  bool askName = false;
  bool askAddress = false;
  bool loading = false;
  String? error;
  int cooldown = 0;
  Timer? timer;

  @override
  void dispose() {
    timer?.cancel();
    phoneCtrl.dispose();
    codeCtrl.dispose();
    firstCtrl.dispose();
    lastCtrl.dispose();
    addressCtrl.dispose();
    super.dispose();
  }

  String _msg(Object e) => e.toString().replaceFirst('Exception: ', '');

  void _startCooldown() {
    timer?.cancel();
    setState(() => cooldown = 30);
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (cooldown <= 1) {
        t.cancel();
        if (mounted) setState(() => cooldown = 0);
      } else if (mounted) {
        setState(() => cooldown--);
      }
    });
  }

  Future<void> sendCode() async {
    final phone = cleanPhone(phoneCtrl.text);
    if (!RegExp(r'^\d{8}$').hasMatch(phone)) {
      setState(() => error = 'Numéro invalide (8 chiffres)');
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await requestOtp(phone);
      if (!mounted) return;
      setState(() => codeSent = true);
      _startCooldown();
    } catch (e) {
      if (mounted) setState(() => error = _msg(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  /// Apres le code: nom -> adresse -> termine
  void _next() {
    if (!hasName) {
      setState(() => askName = true);
    } else if (!hasAddress) {
      _goAddress();
    } else {
      Navigator.pop(context, true);
    }
  }

  void _goAddress() {
    setState(() {
      askName = false;
      askAddress = true;
    });
    // la carte s'ouvre toute seule et se centre sur le GPS
    WidgetsBinding.instance.addPostFrameCallback((_) => pickOnMap());
  }

  Future<void> verify() async {
    final code = codeCtrl.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => error = 'Entrez le code à 6 chiffres');
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await verifyOtp(cleanPhone(phoneCtrl.text), code);
      if (!mounted) return;
      _next();
    } catch (e) {
      if (mounted) setState(() => error = _msg(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> submitName() async {
    final first = firstCtrl.text.trim();
    final last = lastCtrl.text.trim();
    if (first.length < 2 || last.length < 2) {
      setState(() => error = 'Entrez votre prénom et votre nom');
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await updateName('$first $last');
      if (!mounted) return;
      if (hasAddress) {
        Navigator.pop(context, true);
      } else {
        _goAddress();
      }
    } catch (e) {
      if (mounted) setState(() => error = _msg(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> pickOnMap() async {
    final p = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerPage(initial: pos, autoLocate: pos == null),
      ),
    );
    if (p != null && mounted) setState(() => pos = p);
  }

  Future<void> submitAddress() async {
    final addr = addressCtrl.text.trim();
    if (addr.length < 6) {
      setState(() => error = 'Entrez votre adresse (rue, quartier, repère)');
      return;
    }
    if (pos == null) {
      setState(() => error = 'Placez votre position sur la carte');
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await updateProfile(
          address: addr, lat: pos!.latitude, lng: pos!.longitude);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = _msg(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  InputDecoration _dec(String label, IconData icon, {String? hint}) {
    OutlineInputBorder b(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c));
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: kMuted, size: 20),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: b(kLine),
      focusedBorder: b(kGreen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = askAddress
        ? 'Où livrer ?'
        : askName
            ? 'Bienvenue 👋'
            : codeSent
                ? 'Entrez le code'
                : 'Connexion';
    final subtitle = askAddress
        ? 'Une seule fois. Vous pourrez la modifier à tout moment.'
        : askName
            ? 'Dites-nous qui vous êtes (une seule fois)'
            : codeSent
                ? 'Nous avons envoyé un code à 6 chiffres au ${phoneCtrl.text}'
                : 'Entrez votre numéro de téléphone pour continuer';
    final buttonLabel = askAddress
        ? 'Terminer'
        : askName
            ? 'Continuer'
            : codeSent
                ? 'Valider'
                : 'Recevoir le code';
    final VoidCallback onPressed = askAddress
        ? submitAddress
        : askName
            ? submitName
            : (codeSent ? verify : sendCode);

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: kBg,
        elevation: 0,
        foregroundColor: kInk,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                    color: kGreen, borderRadius: BorderRadius.circular(24)),
                child: const Center(
                    child: Text('🥬', style: TextStyle(fontSize: 38))),
              ),
            ),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    fontSize: 24, fontWeight: FontWeight.w800, color: kInk)),
            const SizedBox(height: 6),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 13, color: kMuted)),
            const SizedBox(height: 28),

            // ----- Champs -----
            if (askAddress)
              Column(
                children: [
                  GestureDetector(
                    onTap: pickOnMap,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: pos == null
                            ? Colors.white
                            : const Color(0xFFE3F1E4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: pos == null ? kLine : kGreen),
                      ),
                      child: Row(children: [
                        Icon(
                            pos == null
                                ? Icons.my_location
                                : Icons.check_circle,
                            color: kGreen),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            pos == null
                                ? 'Utiliser ma position sur la carte'
                                : 'Position enregistrée (appuyez pour modifier)',
                            style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: kInk),
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: kMuted),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: addressCtrl,
                    minLines: 2,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _dec('Adresse', Icons.home_outlined,
                        hint: 'Rue, numéro, étage, repère'),
                  ),
                ],
              )
            else if (askName)
              Column(
                children: [
                  TextField(
                    controller: firstCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: _dec('Prénom', Icons.person_outline,
                        hint: 'Ex : Amine'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: lastCtrl,
                    textCapitalization: TextCapitalization.words,
                    onSubmitted: (_) => submitName(),
                    decoration: _dec('Nom', Icons.badge_outlined,
                        hint: 'Ex : Ben Salah'),
                  ),
                ],
              )
            else if (!codeSent)
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                autofocus: true,
                onSubmitted: (_) => sendCode(),
                decoration: _dec('Téléphone', Icons.phone_outlined,
                    hint: '22 000 000'),
              )
            else
              TextField(
                controller: codeCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onSubmitted: (_) => verify(),
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.w700),
                decoration:
                    _dec('Code', Icons.lock_outline).copyWith(counterText: ''),
              ),

            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(error!,
                    style: GoogleFonts.poppins(
                        fontSize: 12.5, color: Colors.red.shade700)),
              ),
            const SizedBox(height: 18),

            SizedBox(
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: kGreen,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: loading ? null : onPressed,
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white))
                    : Text(buttonLabel,
                        style: GoogleFonts.poppins(
                            fontSize: 14, fontWeight: FontWeight.w700)),
              ),
            ),

            if (askAddress)
              TextButton(
                onPressed: loading ? null : () => Navigator.pop(context, true),
                child: Text('Plus tard',
                    style: GoogleFonts.poppins(color: kMuted)),
              ),

            if (codeSent && !askName && !askAddress) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: cooldown > 0 || loading ? null : sendCode,
                child: Text(
                    cooldown > 0
                        ? 'Renvoyer le code dans ${cooldown}s'
                        : 'Renvoyer le code',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600, color: kDarkGreen)),
              ),
              TextButton(
                onPressed: () => setState(() {
                  codeSent = false;
                  codeCtrl.clear();
                  error = null;
                }),
                child: Text('Changer de numéro',
                    style: GoogleFonts.poppins(color: kMuted)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}