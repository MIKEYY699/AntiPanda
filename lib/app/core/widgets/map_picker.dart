import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../services/service_area.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Why the phone's own location could not be used, in words for the user.
class LocationProblem implements Exception {
  const LocationProblem(this.message);

  final String message;
}

Future<LatLng> _phoneLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const LocationProblem(
      'Location is off on this phone. Turn it on, or move the map yourself.',
    );
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw const LocationProblem(
      'This app may not use your location. Move the map yourself, or allow it '
      'in the phone’s settings.',
    );
  }
  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 15),
    ),
  );
  return LatLng(position.latitude, position.longitude);
}

/// A map with a pin in the middle. Only a place inside the town can be chosen,
/// and is given back when the page closes.
class MapPicker extends StatefulWidget {
  const MapPicker({super.key, required this.title, this.initial});

  final String title;
  final LatLng? initial;

  /// Replaced in tests, which have no location and no internet.
  @visibleForTesting
  static Future<LatLng> Function() locate = _phoneLocation;
  @visibleForTesting
  static bool showStreets = true;

  static Future<LatLng?> open(
    BuildContext context, {
    required String title,
    LatLng? initial,
  }) => Navigator.of(context, rootNavigator: true).push<LatLng>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => MapPicker(title: title, initial: initial),
    ),
  );

  @override
  State<MapPicker> createState() => _MapPickerState();
}

class _MapPickerState extends State<MapPicker> {
  final _map = MapController();
  late LatLng _place = widget.initial ?? ServiceArea.current.value.center;

  /// The town's centre, where the map opens, is nobody's address.
  late bool _placed = widget.initial != null;
  bool _locating = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    ServiceArea.load();
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _moved(MapCamera camera, bool byHand) {
    setState(() {
      _place = camera.center;
      if (byHand) {
        _placed = true;
        _problem = null;
      }
    });
  }

  Future<void> _useMyLocation() async {
    setState(() {
      _locating = true;
      _problem = null;
    });
    String? problem;
    try {
      final here = await MapPicker.locate();
      if (!mounted) return;
      final area = ServiceArea.current.value;
      if (area.contains(here)) {
        _placed = true;
        _map.move(here, 17);
      } else {
        problem =
            'You are outside ${area.name} right now. Move the map to the '
            'place in town instead.';
      }
    } on LocationProblem catch (error) {
      problem = error.message;
    } catch (_) {
      problem = 'Could not find where you are. Move the map yourself.';
    }
    if (!mounted) return;
    setState(() {
      _locating = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: Obx(() {
        final area = ServiceArea.current.value;
        final inside = area.contains(_place);
        return Column(
          children: [
            Expanded(child: _mapWith(area, inside)),
            _panel(area, inside),
          ],
        );
      }),
    );
  }

  Widget _mapWith(ServiceArea area, bool inside) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final edge = inside ? AppColors.primary : AppColors.destructive;
    return Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: _place,
            initialZoom: widget.initial == null ? 13.5 : 17,
            minZoom: 11,
            maxZoom: 19,
            backgroundColor: AppColors.muted,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onPositionChanged: _moved,
          ),
          children: [
            if (MapPicker.showStreets)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.directbite.directbite',
                tileBuilder: dark ? darkModeTileBuilder : null,
              ),
            CircleLayer(
              circles: [
                CircleMarker(
                  point: area.center,
                  radius: area.radius,
                  useRadiusInMeter: true,
                  color: edge.withValues(alpha: 0.07),
                  borderColor: edge,
                  borderStrokeWidth: 2,
                ),
              ],
            ),
          ],
        ),
        // OpenStreetMap asks for this wherever its map is shown.
        Positioned(
          top: 0,
          right: 0,
          child: ColoredBox(
            color: AppColors.background.withValues(alpha: 0.75),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                '© OpenStreetMap contributors',
                textScaler: TextScaler.noScaling,
                style: AppText.detail.copyWith(fontSize: 11),
              ),
            ),
          ),
        ),
        // The tip of the pin is the chosen place.
        IgnorePointer(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 42),
              child: Icon(
                Icons.location_on_rounded,
                size: 50,
                color: edge,
                shadows: const [Shadow(color: Colors.black38, blurRadius: 10)],
              ),
            ),
          ),
        ),
        Positioned(
          right: 14,
          bottom: 14,
          child: FloatingActionButton.extended(
            heroTag: null,
            backgroundColor: AppColors.card,
            foregroundColor: AppColors.foreground,
            onPressed: _locating ? null : _useMyLocation,
            icon: _locating
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.my_location_rounded, color: AppColors.primary),
            label: Text(_locating ? 'Finding you…' : 'Use my location'),
          ),
        ),
      ],
    );
  }

  Widget _panel(ServiceArea area, bool inside) {
    final (icon, color, text) = _problem != null
        ? (Icons.info_outline_rounded, AppColors.warning, _problem!)
        : !_placed
        ? (
            Icons.open_with_rounded,
            AppColors.mutedForeground,
            'Move the map until the pin is on the door.',
          )
        : inside
        ? (
            Icons.check_circle_rounded,
            AppColors.success,
            'This place is in ${area.name}.',
          )
        : (
            Icons.wrong_location_outlined,
            AppColors.destructive,
            'This is outside ${area.name}. DirectBite only works inside the '
                'circle.',
          );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 22, color: color),
                const SizedBox(width: 10),
                Expanded(child: Text(text, style: AppText.name)),
              ],
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _placed && inside
                  ? () => Navigator.of(context).pop(_place)
                  : null,
              child: const Text('Use this place'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the map from a form, and shows whether a place was chosen.
class MapField extends StatelessWidget {
  const MapField({
    super.key,
    required this.title,
    required this.place,
    required this.onChanged,
  });

  /// Heading of the map page.
  final String title;
  final LatLng? place;
  final ValueChanged<LatLng> onChanged;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final area = ServiceArea.current.value;
      final chosen = place;
      final inside = chosen != null && area.contains(chosen);
      return FormField<LatLng>(
        validator: (_) => chosen == null
            ? 'Mark the place on the map.'
            : inside
            ? null
            : 'This place is outside ${area.name}.',
        builder: (field) {
          // Fixed since the last check.
          final error = inside ? null : field.errorText;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: inside ? AppColors.successSoft : AppColors.background,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: error != null
                        ? AppColors.destructive
                        : inside
                        ? AppColors.success
                        : AppColors.border,
                  ),
                ),
                child: InkWell(
                  onTap: () async {
                    FocusScope.of(context).unfocus();
                    final place = await MapPicker.open(
                      context,
                      title: title,
                      initial: chosen,
                    );
                    if (place != null) onChanged(place);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Icon(
                          inside
                              ? Icons.where_to_vote_rounded
                              : Icons.add_location_alt_outlined,
                          size: 24,
                          color: inside ? AppColors.success : AppColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                inside
                                    ? 'Marked on the map'
                                    : 'Mark on the map',
                                style: AppText.name,
                              ),
                              Text(
                                inside
                                    ? 'In ${area.name}. Tap to change.'
                                    : 'Must be in ${area.name}',
                                style: AppText.detail,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.mutedForeground,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    error,
                    style: AppText.detail.copyWith(
                      color: AppColors.destructive,
                    ),
                  ),
                ),
            ],
          );
        },
      );
    });
  }
}
