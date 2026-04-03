import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../../models/recycling_location.dart';
import '../../services/firestore_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _firestore = FirestoreService();
  String _filter = 'all';

  static const _almaty = LatLng(43.238949, 76.889709);

  Future<void> _openDirections(RecyclingLocation location) async {
    final uri = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${location.latitude},${location.longitude}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return StreamBuilder<List<RecyclingLocation>>(
      stream: _firestore.locationsStream(materialFilter: _filter),
      builder: (context, snapshot) {
        final locations = snapshot.data ?? [];
        final markers = locations
            .map(
              (loc) => Marker(
                markerId: MarkerId(loc.id),
                position: LatLng(loc.latitude, loc.longitude),
                infoWindow: InfoWindow(
                  title: loc.name,
                  snippet: loc.acceptedMaterials.join(', '),
                  onTap: () => _openDirections(loc),
                ),
              ),
            )
            .toSet();

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(t.t('map'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(t.t('nearestCenters'), style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                _FilterChip(label: 'All', value: 'all', current: _filter, onTap: () => setState(() => _filter = 'all')),
                _FilterChip(label: 'Plastic', value: 'plastic', current: _filter, onTap: () => setState(() => _filter = 'plastic')),
                _FilterChip(label: 'Paper', value: 'paper', current: _filter, onTap: () => setState(() => _filter = 'paper')),
                _FilterChip(label: 'Glass', value: 'glass', current: _filter, onTap: () => setState(() => _filter = 'glass')),
                _FilterChip(label: 'Metal', value: 'metal', current: _filter, onTap: () => setState(() => _filter = 'metal')),
              ],
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Container(
                height: 280,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFC8E6C9)),
                  color: Colors.white,
                ),
                child: GoogleMap(
                  initialCameraPosition: const CameraPosition(target: _almaty, zoom: 12),
                  markers: markers,
                  myLocationButtonEnabled: true,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(t.t('materials'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            if (locations.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('No locations found for this filter.'),
                ),
              )
            else
              ...locations.map(
                (loc) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.location_on_outlined, color: Color(0xFF2E7D32)),
                    title: Text(loc.name),
                    subtitle: Text(loc.acceptedMaterials.join(', ')),
                    trailing: IconButton(
                      icon: const Icon(Icons.directions),
                      onPressed: () => _openDirections(loc),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final String value;
  final String current;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.value, required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final selected = value == current;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: const Color(0xFF2E7D32),
      labelStyle: TextStyle(color: selected ? Colors.white : const Color(0xFF1B5E20)),
      side: const BorderSide(color: Color(0xFFC8E6C9)),
      backgroundColor: Colors.white,
    );
  }
}
