import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../main.dart';
import '../models/ride_session.dart';

class RideOption {
  final String name, subtitle, eta;
  final IconData icon;
  const RideOption(this.name, this.subtitle, this.eta, this.icon);
}

const rides = [
  RideOption(
    'Standard',
    'Your everyday escape',
    '3 min',
    Icons.directions_car_rounded,
  ),
  RideOption(
    'Premium',
    'A little more exceptional',
    '5 min',
    Icons.electric_car_rounded,
  ),
  RideOption('XL', 'Room for everyone', '7 min', Icons.airport_shuttle_rounded),
];

class DraggableBottomSheet extends StatelessWidget {
  final int selected;
  final bool booking;
  final String destination;
  final ValueChanged<int> onSelected;
  final VoidCallback onBook;
  const DraggableBottomSheet({
    super.key,
    required this.selected,
    required this.booking,
    required this.destination,
    required this.onSelected,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    initialChildSize: .50,
    minChildSize: .30,
    maxChildSize: .78,
    snap: true,
    snapSizes: const [.30, .50, .78],
    builder: (context, controller) => Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: .09)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black38,
            blurRadius: 32,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Your next move.',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.8,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$destination · ${minutesFor(destination)} min trip',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  height:
                      174 *
                      MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: rides.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final ride = rides[index];
                      final active = index == selected;
                      final price = fareFor(
                        index,
                        destination,
                      ).toStringAsFixed(2);
                      return Semantics(
                        selected: active,
                        button: true,
                        label: '${ride.name}, $price dollars, ${ride.eta} away',
                        child: InkWell(
                          onTap: booking ? null : () => onSelected(index),
                          borderRadius: BorderRadius.circular(20),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            width:
                                148 *
                                MediaQuery.textScalerOf(
                                  context,
                                ).scale(1).clamp(1, 1.6),
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color: active
                                  ? mint.withValues(alpha: .12)
                                  : const Color(0xFF22292B),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: active ? mint : Colors.transparent,
                                width: 1.3,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Icon(
                                      ride.icon,
                                      color: active ? mint : Colors.white70,
                                      size: 38,
                                    ),
                                    if (active)
                                      const Icon(
                                        Icons.check_circle,
                                        color: mint,
                                        size: 16,
                                      ),
                                  ],
                                ),
                                const Spacer(),
                                Text(
                                  ride.name,
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  '${ride.eta} away',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.white54,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '\$$price',
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 21,
                                    color: active ? mint : Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'THE JOURNEY',
                  style: TextStyle(fontSize: 10, letterSpacing: 2, color: mint),
                ),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.my_location, color: mint),
                  title: Text('Market Street', style: TextStyle(fontSize: 14)),
                  subtitle: Text('Your pickup · San Francisco'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.flag_outlined, color: mint),
                  title: Text(
                    destination,
                    style: const TextStyle(fontSize: 14),
                  ),
                  subtitle: Text(
                    '${minutesFor(destination)} min · Estimated trip',
                  ),
                ),
              ],
            ),
          ),
          // Outside the scroll view: the primary action stays visible at every snap.
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.credit_card, size: 16, color: Colors.white70),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Personal •••• 4242  ·  Demo fare',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: booking ? null : onBook,
                      style: FilledButton.styleFrom(
                        backgroundColor: mint,
                        foregroundColor: const Color(0xFF13221B),
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: Text(
                        'Let’s go · ${rides[selected].name}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 350.ms),
  );
}
