import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

enum RidePhase { choosing, matching, arriving, pickup, riding, complete }

/// Local, cancellable simulation. The UI never starts real dispatch or payment.
class RideSession extends ChangeNotifier {
  RidePhase phase = RidePhase.choosing;
  double progress = 0;
  int rating = 0;
  Timer? _timer;

  bool get isChoosing => phase == RidePhase.choosing;
  bool get canCancel =>
      phase == RidePhase.matching ||
      phase == RidePhase.arriving ||
      phase == RidePhase.pickup;

  void book() {
    if (!isChoosing) return;
    _run(RidePhase.matching, const Duration(seconds: 2), () {
      _run(
        RidePhase.arriving,
        const Duration(seconds: 8),
        () => _setPhase(RidePhase.pickup),
      );
    });
  }

  void startTrip() {
    if (phase != RidePhase.pickup) return;
    _run(
      RidePhase.riding,
      const Duration(seconds: 15),
      () => _setPhase(RidePhase.complete),
    );
  }

  void _run(RidePhase next, Duration duration, VoidCallback complete) {
    _timer?.cancel();
    _setPhase(next);
    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      progress = (timer.tick * 50 / duration.inMilliseconds).clamp(0, 1);
      if (progress >= 1) {
        _timer?.cancel();

        complete();
      } else {
        notifyListeners();
      }
    });
  }

  void _setPhase(RidePhase next) {
    phase = next;
    progress = 0;
    notifyListeners();
  }

  void cancel() {
    if (!canCancel) return;
    reset();
  }

  void reset() {
    _timer?.cancel();

    rating = 0;
    _setPhase(RidePhase.choosing);
  }

  void rate(int stars) {
    if (phase != RidePhase.complete || stars < 1 || stars > 5) return;
    rating = stars;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();

    super.dispose();
  }
}

/// Interpolate by distance so unequal route segments produce consistent speed.
LatLng pointAlongRoute(List<LatLng> points, double progress) {
  assert(points.isNotEmpty);
  if (points.length == 1 || progress <= 0) return points.first;
  if (progress >= 1) return points.last;
  const distance = Distance();
  final lengths = [
    for (var i = 1; i < points.length; i++) distance(points[i - 1], points[i]),
  ];
  var remaining =
      lengths.fold<double>(0, (sum, length) => sum + length) * progress;
  for (var i = 0; i < lengths.length; i++) {
    if (remaining <= lengths[i] && lengths[i] > 0) {
      final t = remaining / lengths[i];
      return LatLng(
        points[i].latitude + (points[i + 1].latitude - points[i].latitude) * t,
        points[i].longitude +
            (points[i + 1].longitude - points[i].longitude) * t,
      );
    }
    remaining -= lengths[i];
  }
  return points.last;
}

double fareFor(int ride, String destination) => (destination == 'Union Square'
    ? [9.60, 14.80, 19.20]
    : [18.40, 26.80, 32.20])[ride];
int minutesFor(String destination) => destination == 'Union Square' ? 5 : 12;
