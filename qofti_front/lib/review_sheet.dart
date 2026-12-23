import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'home_page.dart' show kGreen, kOrange, kInk, kMuted, kLine;

/// Ouvre le formulaire d'avis. Retourne true si l'avis a été envoyé.
Future<bool> showReviewSheet(BuildContext context, int orderId) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => _ReviewSheet(orderId: orderId),
  );
  return ok == true;
}

class _ReviewSheet extends StatefulWidget {
  final int orderId;
  const _ReviewSheet({required this.orderId});
  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  final commentCtrl = TextEditingController();
  int rating = 0;
  bool sending = false;
  String? error;

  @override
  void dispose() {
    commentCtrl.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (rating == 0) {
      setState(() => error = 'Choisissez une note');
      return;
    }
    setState(() {
      sending = true;
      error = null;
    });
    try {
      await submitReview(widget.orderId, rating, commentCtrl.text.trim());
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        sending = false;
        error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Commande #${widget.orderId}',
                  style: GoogleFonts.poppins(fontSize: 12, color: kMuted)),
              Text('Comment était votre commande ?',
                  style: GoogleFonts.poppins(
                      fontSize: 19, fontWeight: FontWeight.w800, color: kInk)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final on = i < rating;
                  return IconButton(
                    iconSize: 38,
                    onPressed: () => setState(() => rating = i + 1),
                    icon: Icon(on ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: on ? kOrange : kMuted),
                  );
                }),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: commentCtrl,
                minLines: 2,
                maxLines: 3,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                style: GoogleFonts.poppins(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Un commentaire ? (optionnel)',
                  hintStyle: GoogleFonts.poppins(fontSize: 13, color: kMuted),
                  filled: true,
                  fillColor: Colors.white,
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: kLine)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: kGreen)),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(error!,
                      style: GoogleFonts.poppins(
                          fontSize: 12.5, color: Colors.red.shade700)),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kGreen,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: sending ? null : send,
                  child: sending
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: Colors.white))
                      : Text('Envoyer',
                          style:
                              GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}