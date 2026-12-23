import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'addresses.dart';
import 'home_page.dart' show kGreen, kDarkGreen, kInk, kMuted, kLine;
import 'map_picker_page.dart';


const _soft = Color(0xFFE3F1E4);
const _maxAddresses = 5;


class AddressesSheet extends StatefulWidget {
  /// true = ouvre direct l'formulaire (depuis la page commande)
  final bool startWithForm;
  const AddressesSheet({super.key, this.startWithForm = false});
  @override
  State<AddressesSheet> createState() => _AddressesSheetState();
}


class _AddressesSheetState extends State<AddressesSheet> {
  bool form = false;
  Address? editing;
  String label = 'dar';
  final addrCtrl = TextEditingController();
  LatLng? pos;
  bool saving = false;
  int? busy;
  String? error;


  // ce qui est tapé pour chaque type: Dar, Khedma et Autre ont chacun LEUR adresse
  final _drafts = <String, ({Address? address, String text, LatLng? pos})>{};


  @override
  void initState() {
    super.initState();
    form = widget.startWithForm;
    label = _freeLabel();
    loadAddresses().catchError((_) {});
  }


  @override
  void dispose() {
    addrCtrl.dispose();
    super.dispose();
  }


  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));


  String _err(Object e) => e.toString().replaceFirst('Exception: ', '');


  Address? _saved(String l) =>
      addresses.value.where((a) => a.label == l).firstOrNull;


  /// premier type sans adresse (Dar, puis Khedma, sinon Autre)
  String _freeLabel() => _saved('dar') == null
      ? 'dar'
      : _saved('khedma') == null
          ? 'khedma'
          : 'autre';


  /// Dar / Khedma: ouvre l'adresse de ce type si elle existe, sinon champs vides.
  /// Autre: toujours une nouvelle adresse.
  void _switchLabel(String l) {
    if (l == label) return;
    _drafts[label] = (address: editing, text: addrCtrl.text, pos: pos);
    final d = _drafts[l];
    final a = l == 'autre' ? null : _saved(l);
    setState(() {
      label = l;
      error = null;
      if (d != null) {
        editing = d.address;
        addrCtrl.text = d.text;
        pos = d.pos;
      } else {
        editing = a;
        addrCtrl.text = a?.address ?? '';
        pos = a == null ? null : LatLng(a.lat, a.lng);
      }
    });
  }


  void _openForm([Address? a]) {
    _drafts.clear();
    setState(() {
      form = true;
      editing = a;
      label = a?.label ?? _freeLabel();
      addrCtrl.text = a?.address ?? '';
      pos = a == null ? null : LatLng(a.lat, a.lng);
      error = null;
    });
  }


  Future<void> _pickMap() async {
    final p = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerPage(initial: pos, autoLocate: pos == null),
      ),
    );
    if (p != null && mounted) setState(() => pos = p);
  }


  Future<void> _save() async {
    final addr = addrCtrl.text.trim();
    if (addr.length < 6) {
      setState(() => error = 'Entrez votre adresse (rue, quartier, repère)');
      return;
    }
    if (pos == null) {
      setState(() => error = 'Placez votre position sur la carte');
      return;
    }
    final editedId = editing?.id;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      if (editing == null) {
        await addAddress(
            label: label,
            address: addr,
            lat: pos!.latitude,
            lng: pos!.longitude);
      } else {
        await editAddress(editing!.id,
            label: label,
            address: addr,
            lat: pos!.latitude,
            lng: pos!.longitude);
      }
      if (!mounted) return;
      if (widget.startWithForm) {
        // renvoie l'id enregistré (nouvelle adresse = le plus grand id)
        Navigator.pop(
            context,
            editedId ??
                addresses.value
                    .map((a) => a.id)
                    .fold<int>(0, (m, id) => id > m ? id : m));
        return;
      }
      setState(() {
        form = false;
        saving = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = _err(e);
        });
      }
    }
  }


  Future<void> _select(Address a) async {
    try {
      if (!a.isDefault) {
        setState(() => busy = a.id);
        await setDefaultAddress(a.id);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => busy = null);
        _snack(_err(e));
      }
    }
  }


  Future<void> _delete(Address a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Supprimer "${a.labelText}" ?'),
        content: Text(a.address),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await removeAddress(a.id);
    } catch (e) {
      if (mounted) _snack(_err(e));
    }
  }


  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(child: form ? _form() : _list()),
      ),
    );
  }


  // ---------- Liste ----------
  Widget _list() {
    return ValueListenableBuilder<List<Address>>(
      valueListenable: addresses,
      builder: (_, list, __) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Mes adresses',
              style: GoogleFonts.poppins(
                  fontSize: 20, fontWeight: FontWeight.w800, color: kInk)),
          const SizedBox(height: 2),
          Text('Choisissez où vous voulez être livré.',
              style: GoogleFonts.poppins(fontSize: 12.5, color: kMuted)),
          const SizedBox(height: 14),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text('Aucune adresse enregistrée',
                    style: GoogleFonts.poppins(fontSize: 13, color: kMuted)),
              ),
            ),
          for (final a in list) _tile(a),
          const SizedBox(height: 6),
          if (list.length < _maxAddresses)
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: kDarkGreen,
                  side: const BorderSide(color: kGreen),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add, size: 18),
                label: Text('Ajouter une adresse',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
              ),
            )
          else
            Center(
              child: Text('Maximum $_maxAddresses adresses',
                  style: GoogleFonts.poppins(fontSize: 12, color: kMuted)),
            ),
        ],
      ),
    );
  }


  Widget _tile(Address a) {
    return GestureDetector(
      onTap: busy == null ? () => _select(a) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        decoration: BoxDecoration(
          color: a.isDefault ? _soft : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: a.isDefault ? kGreen : kLine),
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
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: kInk)),
                Text(a.address,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 12, color: kMuted)),
              ],
            ),
          ),
          if (busy == a.id)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else ...[
            if (a.isDefault)
              const Icon(Icons.check_circle, color: kGreen, size: 20),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.edit_outlined, size: 19, color: kMuted),
              onPressed: () => _openForm(a),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.delete_outline,
                  size: 19, color: Color(0xFFB4554A)),
              onPressed: () => _delete(a),
            ),
          ],
        ]),
      ),
    );
  }


  // ---------- Formulaire ----------
  Widget _form() {
    const types = [
      ('dar', 'Dar', Icons.home_outlined),
      ('khedma', 'Khedma', Icons.work_outline),
      ('autre', 'Autre', Icons.place_outlined),
    ];
    final has = pos != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            icon: const Icon(Icons.arrow_back, color: kInk),
            onPressed: () => widget.startWithForm
                ? Navigator.pop(context)
                : setState(() => form = false),
          ),
          const SizedBox(width: 10),
          Text(editing == null ? 'Nouvelle adresse' : 'Modifier l\'adresse',
              style: GoogleFonts.poppins(
                  fontSize: 19, fontWeight: FontWeight.w800, color: kInk)),
        ]),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          children: [
            for (final t in types)
              ChoiceChip(
                avatar: Icon(t.$3, size: 17),
                label: Text(t.$2),
                selected: label == t.$1,
                selectedColor: _soft,
                onSelected: saving ? null : (_) => _switchLabel(t.$1),
              ),
          ],
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: _pickMap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: has ? _soft : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: has ? kGreen : kLine),
            ),
            child: Row(children: [
              Icon(has ? Icons.check_circle : Icons.my_location, color: kGreen),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                    has ? 'Position enregistrée' : 'Placer sur la carte',
                    style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: kInk)),
              ),
              Text(has ? 'Modifier' : 'Ouvrir',
                  style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: kGreen)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: addrCtrl,
          minLines: 2,
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          style: GoogleFonts.poppins(fontSize: 13),
          decoration: InputDecoration(
            labelText: 'Adresse',
            hintText: 'Rue, numéro, étage, repère',
            prefixIcon:
                const Icon(Icons.home_outlined, color: kMuted, size: 20),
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
            padding: const EdgeInsets.only(top: 10),
            child: Text(error!,
                style: GoogleFonts.poppins(
                    fontSize: 12.5, color: Colors.red.shade700)),
          ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kGreen,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: saving ? null : _save,
            child: saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white))
                : Text('Enregistrer',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}


