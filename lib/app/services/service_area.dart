import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The one town DirectBite works in: everything within [radius] metres of
/// [center]. Set in the Admin portal; the database checks it again.
class ServiceArea {
  const ServiceArea({
    required this.name,
    required this.center,
    required this.radius,
  });

  final String name;
  final LatLng center;
  final double radius;

  /// Used until the real one has loaded.
  static const qilaDidarSingh = ServiceArea(
    name: 'Qila Didar Singh',
    center: LatLng(32.1340, 74.0145),
    radius: 3000,
  );

  static final Rx<ServiceArea> current = qilaDidarSingh.obs;
  static bool _loaded = false;

  static Future<void> load() async {
    if (_loaded) return;
    try {
      final row = await Supabase.instance.client
          .from('service_area')
          .select('name,lat,lng,radius_m')
          .maybeSingle();
      if (row == null) return;
      current.value = ServiceArea(
        name: row['name'] as String,
        center: LatLng(
          (row['lat'] as num).toDouble(),
          (row['lng'] as num).toDouble(),
        ),
        radius: (row['radius_m'] as num).toDouble(),
      );
      _loaded = true;
    } catch (error) {
      // Tried again next time. Until then the built-in town is used.
      debugPrint('Could not load the service area: $error');
    }
  }

  double metresFromCenter(LatLng place) =>
      const Distance(roundResult: false).as(LengthUnit.Meter, center, place);

  bool contains(LatLng place) => metresFromCenter(place) <= radius;
}
