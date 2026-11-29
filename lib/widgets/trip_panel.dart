import 'package:flutter/material.dart';
import '../main.dart';
import '../models/ride_session.dart';

class TripPanel extends StatelessWidget {
  final RideSession session;
  final String destination, ride;
  final double fare;
  final VoidCallback onCancel, onReset;
  const TripPanel({
    super.key,
    required this.session,
    required this.destination,
    required this.ride,
    required this.fare,
    required this.onCancel,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final phase = session.phase;
    final title = switch (phase) {
      RidePhase.matching => 'Finding your driver',
      RidePhase.arriving => 'Alex is on the way',
      RidePhase.pickup => 'Your ride is here',
      RidePhase.riding => 'Enjoy the city.',
      RidePhase.complete => 'Beautifully arrived.',
      _ => '',
    };
    final subtitle = switch (phase) {
      RidePhase.matching => 'Connecting you with a nearby $ride ride.',
      RidePhase.arriving =>
        'Meet at Market Street · ${((1 - session.progress) * 3).ceil().clamp(1, 3)} min away',
      RidePhase.pickup => 'Meet Alex at the Market Street pickup point.',
      RidePhase.riding =>
        '$destination · ${((1 - session.progress) * minutesFor(destination)).ceil().clamp(1, 12)} min remaining',
      RidePhase.complete => 'You’ve arrived at $destination.',
      _ => '',
    };
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white12),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 30)],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.circle, color: mint, size: 7),
                  const SizedBox(width: 7),
                  const Expanded(
                    child: Text(
                      'NOCTURNE / DEMO JOURNEY',
                      style: TextStyle(
                        color: mint,
                        fontSize: 10,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                  if (session.canCancel)
                    TextButton(
                      onPressed: onCancel,
                      child: const Text('Cancel'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.6,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Text(subtitle, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 18),
              if (phase == RidePhase.matching) ...[
                const LinearProgressIndicator(
                  color: mint,
                  backgroundColor: Colors.white12,
                ),
                const SizedBox(height: 18),
                const Text(
                  'A little anticipation. A better way to move.',
                  style: TextStyle(fontSize: 12),
                ),
              ] else if (phase == RidePhase.complete) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: mint,
                      size: 35,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '\$${fare.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: mint,
                              fontSize: 34,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '$ride · ${minutesFor(destination)} min · Demo receipt',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'No charge made · Personal •••• 4242',
                  style: TextStyle(fontSize: 11),
                ),
                const Divider(height: 28, color: Colors.white12),
                Text(
                  session.rating == 0
                      ? 'How was your ride with Alex?'
                      : 'Thank you for the ${session.rating}-star rating.',
                  style: const TextStyle(fontSize: 13),
                ),
                Wrap(
                  children: List.generate(
                    5,
                    (index) => IconButton(
                      tooltip: 'Rate ${index + 1} stars',
                      onPressed: () => session.rate(index + 1),
                      icon: Icon(
                        index < session.rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: mint,
                        size: 30,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onReset,
                    child: const Text('Plan another ride'),
                  ),
                ),
              ] else ...[
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 26,
                      backgroundColor: mint,
                      foregroundColor: surface,
                      child: Text(
                        'AL',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 13),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Alex Laurent',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            '★ 4.98  ·  1,240 trips',
                            style: TextStyle(fontSize: 11, color: mint),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.verified_user_outlined, color: mint),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .04),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.directions_car, color: Colors.white70),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$ride · ${ride == 'XL'
                              ? 'Black SUV'
                              : ride == 'Premium'
                              ? 'Silver sedan'
                              : 'White sedan'}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'NCT 240',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (phase == RidePhase.pickup)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: session.startTrip,
                      child: const Text('I’m onboard · Start trip'),
                    ),
                  )
                else
                  LinearProgressIndicator(
                    value: session.progress,
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(8),
                    color: mint,
                    backgroundColor: Colors.white12,
                  ),
              ],
              const SizedBox(height: 12),
              const Text(
                'Simulated journey · Accelerated for this demo',
                style: TextStyle(fontSize: 10, color: Colors.white38),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
