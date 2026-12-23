import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'address_sheet.dart';
import 'addresses.dart';
import 'home_page.dart' show kGreen, kDarkGreen, kInk, kMuted, kLine;


/// l'adresse mekhtara, sinon l'principale
Address? chosenAddress(int? id) {
  final l = addresses.value;
  return l.where((a) => a.id == id).firstOrNull ??
      l.where((a) => a.isDefault).firstOrNull;
}


class AddressPicker extends StatelessWidget {
  final int? selectedId;
  final ValueChanged<int> onSelect;
  const AddressPicker(
      {super.key, required this.selectedId, required this.onSelect});


  Future<void> _add(BuildContext context) async {
    final id = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const AddressesSheet(startWithForm: true),
    );
    if (id != null) onSelect(id); // null = fermé sans enregistrer
  }


  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Address>>(
      valueListenable: addresses,
      builder: (context, list, _) {
        final current = chosenAddress(selectedId)?.id;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Livrer à',
                style: GoogleFonts.poppins(
                    fontSize: 16, fontWeight: FontWeight.w700, color: kInk)),
            const SizedBox(height: 8),
            if (list.isEmpty)
              Text('Aucune adresse enregistrée',
                  style: GoogleFonts.poppins(fontSize: 12.5, color: kMuted)),
            for (final a in list)
              GestureDetector(
                onTap: () => onSelect(a.id),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: a.id == current
                        ? const Color(0xFFE3F1E4)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: a.id == current ? kGreen : kLine),
                  ),
                  child: Row(children: [
                    Icon(a.icon, color: kDarkGreen),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.labelText,
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w700, color: kInk)),
                          Text(a.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                  fontSize: 12, color: kMuted)),
                        ],
                      ),
                    ),
                    Icon(
                        a.id == current
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: kGreen),
                  ]),
                ),
              ),
            if (list.length < 5)
              TextButton.icon(
                onPressed: () => _add(context),
                icon: const Icon(Icons.add, color: kGreen),
                label: Text('Nouvelle adresse',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700, color: kGreen)),
              ),
          ],
        );
      },
    );
  }
}

