import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'main.dart';
import 'widgets/draggable_bottom_sheet.dart';
import 'widgets/trip_panel.dart';
import 'models/ride_session.dart';

// Deliberately local: replace these street-following waypoints with a routing API.
const demoRoute = <LatLng>[
  LatLng(37.7841, -122.4077),
  LatLng(37.7855, -122.4059),
  LatLng(37.7870, -122.4040),
  LatLng(37.7885, -122.4021),
  LatLng(37.7900, -122.4002),
  LatLng(37.7915, -122.3983),
  LatLng(37.7930, -122.3964),
  LatLng(37.7943, -122.3947),
  LatLng(37.7955, -122.3932),
];

const demoRoutePickup = LatLng(37.7841, -122.4077);

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});
  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with TickerProviderStateMixin {
  final _map = MapController();
  final _session = RideSession();
  RidePhase _lastPhase = RidePhase.choosing;
  bool get _booking => !_session.isChoosing;
  final _approach = const [
    LatLng(37.7810, -122.4116),
    LatLng(37.7825, -122.4097),
    demoRoutePickup,
  ];
  late final AnimationController _routeAnimation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  late final AnimationController _cameraAnimation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  List<double>? _matrix;
  List<LatLng> _route = demoRoute;
  int _selected = 0, _tileGeneration = 0;
  bool _ready = false, _loading = true, _tileError = false;
  double _sheetExtent = .50;
  String _destination = 'Ferry Building';
  Timer? _tileTimeout;
  LatLng? _cameraStart, _cameraEnd;
  double _zoomStart = 14, _zoomEnd = 14;

  @override
  void initState() {
    super.initState();
    _session.addListener(_onPhaseChanged);
    _loadStyle();
    _startTimeout();
    _cameraAnimation.addListener(() {
      if (!_ready || _cameraStart == null) return;
      final t = Curves.easeInOutCubic.transform(_cameraAnimation.value);
      _map.move(
        LatLng(
          lerpDouble(_cameraStart!.latitude, _cameraEnd!.latitude, t)!,
          lerpDouble(_cameraStart!.longitude, _cameraEnd!.longitude, t)!,
        ),
        lerpDouble(_zoomStart, _zoomEnd, t)!,
      );
    });
  }

  Future<void> _loadStyle() async {
    try {
      final json =
          jsonDecode(await rootBundle.loadString('assets/map_style.json'))
              as Map<String, dynamic>;
      final matrix = (json['matrix'] as List)
          .map((e) => (e as num).toDouble())
          .toList();
      if (matrix.length != 20) {
        throw const FormatException('Expected a 4×5 matrix');
      }
      if (mounted) setState(() => _matrix = matrix);
    } catch (_) {
      // Keep a dark map even if a customized style asset is invalid.
      if (mounted) {
        setState(
          () => _matrix = [
            -.14,
            -.28,
            -.04,
            0,
            139,
            -.13,
            -.27,
            -.04,
            0,
            143,
            -.11,
            -.25,
            -.04,
            0,
            145,
            0,
            0,
            0,
            1,
            0,
          ],
        );
      }
    }
  }

  void _startTimeout() {
    _tileTimeout?.cancel();
    _tileTimeout = Timer(const Duration(seconds: 12), () {
      if (mounted && _loading) {
        setState(() {
          _loading = false;
          _tileError = true;
        });
      }
    });
  }

  void _tileLoaded() {
    if (!mounted || !_loading) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _loading = false);
    });
  }

  void _fitRoute() {
    if (!_ready) return;
    _cameraAnimation.stop();
    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top + 155;
    // At maximum sheet height little map remains visible; cap padding so
    // CameraFit always has a positive viewport, including in landscape.
    final bottom = math.min(size.height * _sheetExtent + 25, size.height * .57);
    final fit = CameraFit.bounds(
      bounds: LatLngBounds.fromPoints([
        ..._route,
        if (_session.phase == RidePhase.arriving) ..._approach,
      ]),
      padding: EdgeInsets.fromLTRB(
        60,
        math.min(top, size.height * .22),
        60,
        bottom,
      ),
      maxZoom: 15,
    ).fit(_map.camera);
    _cameraStart = _map.camera.center;
    _cameraEnd = fit.center;
    _zoomStart = _map.camera.zoom;
    _zoomEnd = fit.zoom;
    if (MediaQuery.disableAnimationsOf(context)) {
      _map.move(fit.center, fit.zoom);
    } else {
      _cameraAnimation.forward(from: 0);
    }
  }

  void _selectRide(int value) {
    setState(() => _selected = value);
    if (MediaQuery.disableAnimationsOf(context)) {
      _routeAnimation.value = 1;
    } else {
      _routeAnimation.forward(from: 0);
    }
    _fitRoute();
  }

  Future<void> _chooseDestination() async {
    final choice = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Where to?',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text('Explore a demo destination'),
              ListTile(
                leading: const Icon(Icons.water, color: mint),
                title: const Text('Ferry Building'),
                subtitle: const Text('Embarcadero · 12 min'),
                onTap: () => Navigator.pop(context, 0),
              ),
              ListTile(
                leading: const Icon(Icons.park_outlined, color: mint),
                title: const Text('Union Square'),
                subtitle: const Text('Geary Street · 5 min'),
                onTap: () => Navigator.pop(context, 1),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    setState(() {
      _destination = choice == 0 ? 'Ferry Building' : 'Union Square';
      _route = choice == 0
          ? demoRoute
          : [
              demoRoute.first,
              const LatLng(37.7855, -122.4059),
              const LatLng(37.7863, -122.4070),
              const LatLng(37.7879, -122.4075),
            ];
    });
    _selectRide(_selected);
  }

  void _onPhaseChanged() {
    if (_session.phase == _lastPhase) return;
    _lastPhase = _session.phase;
    setState(() {
      _sheetExtent = _session.isChoosing
          ? .50
          : _session.phase == RidePhase.complete
          ? .62
          : .52;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fitRoute();
    });
  }

  void _book() {
    HapticFeedback.lightImpact();
    _routeAnimation.value = 1;
    _session.book();
  }

  Future<void> _cancelRide() async {
    final cancel = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this ride?'),
        content: const Text(
          'You can choose another ride right away. There is no cancellation charge in this demo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep ride'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel ride'),
          ),
        ],
      ),
    );
    if (mounted && cancel == true) _session.cancel();
  }

  List<LatLng> _visibleRoute(double t) {
    final position = t * (_route.length - 1);
    final index = position.floor();
    if (index >= _route.length - 1) return _route;
    return [
      ..._route.take(index + 1),
      LatLng(
        lerpDouble(
          _route[index].latitude,
          _route[index + 1].latitude,
          position - index,
        )!,
        lerpDouble(
          _route[index].longitude,
          _route[index + 1].longitude,
          position - index,
        )!,
      ),
    ];
  }

  @override
  void dispose() {
    _session.dispose();
    _tileTimeout?.cancel();
    _cameraAnimation.dispose();
    _routeAnimation.dispose();
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            if (_matrix != null)
              FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCenter: demoRoute.first,
                  initialZoom: 15,
                  backgroundColor: const Color(0xFF172022),
                  minZoom: 3,
                  maxZoom: 18,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onPositionChanged: (_, hasGesture) {
                    if (hasGesture) _cameraAnimation.stop();
                  },
                  onMapReady: () {
                    _ready = true;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _selectRide(_selected);
                    });
                  },
                ),
                children: [
                  ColorFiltered(
                    colorFilter: ColorFilter.matrix(_matrix!),
                    child: TileLayer(
                      key: ValueKey(_tileGeneration),
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.nocturne_ride',
                      tileBuilder: (context, image, tile) {
                        if (tile.loadFinishedAt != null && !tile.loadError) {
                          _tileLoaded();
                        }
                        return image;
                      },
                      errorTileCallback: (_, _, _) {
                        if (mounted && !_tileError) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) {
                              setState(() {
                                _tileError = true;
                                _loading = false;
                              });
                            }
                          });
                        }
                      },
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _routeAnimation,
                    builder: (_, _) => PolylineLayer(
                      polylines: [
                        if (_session.phase == RidePhase.arriving)
                          Polyline(
                            points: _approach,
                            strokeWidth: 3,
                            color: Colors.white54,
                          ),
                        Polyline(
                          points: _visibleRoute(_routeAnimation.value),
                          strokeWidth: 15,
                          color: mint.withValues(alpha: .10),
                        ),
                        Polyline(
                          points: _visibleRoute(_routeAnimation.value),
                          strokeWidth: 4,
                          color: mint,
                        ),
                      ],
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _session,
                    builder: (_, _) => MarkerLayer(
                      markers: [
                        Marker(
                          point: switch (_session.phase) {
                            RidePhase.arriving => pointAlongRoute(
                              _approach,
                              _session.progress,
                            ),
                            RidePhase.riding => pointAlongRoute(
                              _route,
                              _session.progress,
                            ),
                            RidePhase.complete => _route.last,
                            _ => _route.first,
                          },
                          width: 60,
                          height: 60,
                          child: Container(
                            decoration: BoxDecoration(
                              color: mint.withValues(alpha: .15),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: mint.withValues(alpha: .25),
                              ),
                            ),
                            child: Center(
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: mint,
                                  borderRadius: BorderRadius.circular(13),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black45,
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.directions_car_filled_rounded,
                                  color: Color(0xFF17251D),
                                  size: 25,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Marker(
                          point: _route.last,
                          width: 44,
                          height: 44,
                          child: Container(
                            decoration: BoxDecoration(
                              color: surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: mint, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black38,
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.flag_rounded,
                              color: mint,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 210,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF101719).withValues(alpha: .94),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.nightlight_round,
                          color: mint,
                          size: 21,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'nocturne',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -1,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.circle, color: mint, size: 6),
                              SizedBox(width: 6),
                              Text(
                                'SAN FRANCISCO',
                                style: TextStyle(
                                  fontSize: 8,
                                  letterSpacing: 1.2,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(
                      height: 24,
                      child: _sheetExtent > .65
                          ? Align(
                              alignment: Alignment.centerLeft,
                              child: GestureDetector(
                                onTap: () => launchUrl(
                                  Uri.parse(
                                    'https://www.openstreetmap.org/copyright',
                                  ),
                                ),
                                child: const Text(
                                  '© OpenStreetMap contributors',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                            )
                          : null,
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: Material(
                          color: surface.withValues(alpha: .82),
                          child: InkWell(
                            onTap: _booking ? null : _chooseDestination,
                            child: Container(
                              padding: const EdgeInsets.all(17),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _booking
                                        ? Icons.flag_outlined
                                        : Icons.search_rounded,
                                    color: mint,
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _booking ? _destination : 'Where to?',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward,
                                    size: 19,
                                    color: Colors.white54,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ).animate().fadeIn(duration: 500.ms),
            if (_sheetExtent <= .65)
              Positioned(
                right: 22,
                bottom: constraints.maxHeight * _sheetExtent + 22,
                child: FloatingActionButton.small(
                  heroTag: 'recenter',
                  tooltip: 'Fit route',
                  onPressed: _fitRoute,
                  backgroundColor: surface,
                  foregroundColor: mint,
                  child: const Icon(Icons.center_focus_strong),
                ),
              ),
            if (_sheetExtent <= .65)
              Positioned(
                left: 24,
                bottom: constraints.maxHeight * _sheetExtent + 15,
                child: GestureDetector(
                  onTap: () => launchUrl(
                    Uri.parse('https://www.openstreetmap.org/copyright'),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: surface.withValues(alpha: .9),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: const Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 9, color: Colors.white70),
                    ),
                  ),
                ),
              ),
            if (_loading || _tileError)
              Positioned(
                top: MediaQuery.paddingOf(context).top + 156,
                left: 24,
                right: 24,
                child: Material(
                  color: surface,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        if (_loading)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          const Icon(
                            Icons.cloud_off_outlined,
                            size: 16,
                            color: mint,
                          ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _loading
                                ? 'Finding your corner of the city…'
                                : 'Map unavailable. Your demo route is ready.',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        if (_tileError)
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _tileError = false;
                                _loading = true;
                                _tileGeneration++;
                              });
                              _startTimeout();
                            },
                            child: const Text('Retry'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            if (_session.isChoosing)
              NotificationListener<DraggableScrollableNotification>(
                onNotification: (notification) {
                  setState(() => _sheetExtent = notification.extent);
                  return false;
                },
                child: DraggableBottomSheet(
                  selected: _selected,
                  booking: _booking,
                  destination: _destination,
                  onSelected: _selectRide,
                  onBook: _book,
                ),
              ),
            if (!_session.isChoosing)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: constraints.maxHeight * _sheetExtent,
                child: ListenableBuilder(
                  listenable: _session,
                  builder: (context, _) => TripPanel(
                    session: _session,
                    destination: _destination,
                    ride: rides[_selected].name,
                    fare: fareFor(_selected, _destination),
                    onCancel: _cancelRide,
                    onReset: _session.reset,
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
