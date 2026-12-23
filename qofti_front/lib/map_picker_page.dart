import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'home_page.dart' show kGreen, kBg, kInk, kMuted, kLine;

// Centre de Jedaida: verifie-le sur Google Maps et ajuste.
const kJedaida = LatLng(36.85, 9.93);
const kZoneKm = 5.0; // meme valeur cote Node (ZONE_KM)

const _dist = Distance();

LatLng _off(double bearing) => _dist.offset(kJedaida, kZoneKm * 1000, bearing);

// Carre qui entoure la zone: la camera ne peut pas en sortir.
final kBounds = LatLngBounds(
  LatLng(_off(180).latitude, _off(270).longitude),
  LatLng(_off(0).latitude, _off(90).longitude),
);

// Contour du cercle de livraison (72 points)
final List<LatLng> kZoneRing = List.generate(
  72,
  (i) => _dist.offset(kJedaida, kZoneKm * 1000, i * 5.0),
);

// Grand rectangle avec un trou = tout ce qui est hors zone est assombri
final List<LatLng> _outer = [
  LatLng(kJedaida.latitude - 1, kJedaida.longitude - 1),
  LatLng(kJedaida.latitude - 1, kJedaida.longitude + 1),
  LatLng(kJedaida.latitude + 1, kJedaida.longitude + 1),
  LatLng(kJedaida.latitude + 1, kJedaida.longitude - 1),
];


class MapPickerPage extends StatefulWidget {
  final LatLng? initial;
  final bool autoLocate;
  const MapPickerPage({super.key, this.initial, this.autoLocate = false});
  @override
  State<MapPickerPage> createState() => _MapPickerPageState();
}
class _MapPickerPageState extends State<MapPickerPage> {
  final map = MapController();
  late LatLng center = _clampToZone(widget.initial ?? kJedaida);
  bool locating = false;
  bool satellite = false;
    @override
  void initState() {
    super.initState();
    if (widget.autoLocate) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
    }
  }

  static LatLng _clampToZone(LatLng p) =>
      _dist.as(LengthUnit.Kilometer, kJedaida, p) <= kZoneKm ? p : kJedaida;

  bool get inZone =>
      _dist.as(LengthUnit.Kilometer, kJedaida, center) <= kZoneKm;

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _locate() async {
    setState(() => locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _snack('Activez le GPS');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        _snack('Autorisez la localisation dans les paramètres');
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      final p = LatLng(pos.latitude, pos.longitude);
      if (_dist.as(LengthUnit.Kilometer, kJedaida, p) > kZoneKm) {
        _snack('Vous êtes hors zone de livraison (Jedaida uniquement)');
        return;
      }
      map.move(p, 17);
      setState(() => center = p);
    } catch (_) {
      _snack('Position indisponible');
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Stack(
        children: [
          FlutterMap(
            mapController: map,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 15,
              minZoom: 13,
              maxZoom: 18,
              cameraConstraint: CameraConstraint.contain(bounds: kBounds),
              onPositionChanged: (cam, hasGesture) {
                center = cam.center;
                if (hasGesture) setState(() {});
              },
            ),
            children: [
              TileLayer(
                urlTemplate: satellite
                    ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                    : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.qofti', // = ton applicationId
              ),
              // hors zone = assombri
              PolygonLayer(
                polygons: [
                  Polygon(
                    points: _outer,
                    holePointsList: [kZoneRing],
                    color: Colors.black.withOpacity(0.45),
                    borderStrokeWidth: 0,
                  ),
                  // contour de la zone
                  Polygon(
                    points: kZoneRing,
                    color: Colors.transparent,
                    borderColor: kGreen,
                    borderStrokeWidth: 3,
                  ),
                ],
              ),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(satellite
                      ? 'Esri, Maxar, Earthstar Geographics'
                      : '© OpenStreetMap contributors'),
                ],
              ),
            ],
          ),

          // pin fixe au centre (la pointe est au centre exact)
          const IgnorePointer(
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 48),
                child: Icon(Icons.location_on, size: 48, color: kGreen),
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                _roundBtn(Icons.arrow_back, () => Navigator.pop(context)),
                const Spacer(),
                _roundBtn(
                  satellite ? Icons.map_outlined : Icons.satellite_alt,
                  () => setState(() => satellite = !satellite),
                ),
                const SizedBox(width: 10),
                _roundBtn(Icons.my_location, locating ? null : _locate),
              ]),
            ),
          ),

          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kLine),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(
                    inZone
                        ? 'Déplacez la carte pour placer le pin sur votre maison'
                        : 'Hors zone de livraison (Jedaida uniquement)',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: inZone ? kMuted : Colors.red.shade700),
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
                      onPressed:
                          inZone ? () => Navigator.pop(context, center) : null,
                      child: Text('Confirmer cette position',
                          style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback? onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: kLine)),
          child: Icon(icon, size: 20, color: kInk),
        ),
      );
}
