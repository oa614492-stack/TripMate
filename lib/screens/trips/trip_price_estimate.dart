import 'package:flutter/material.dart';

import '../../widgets/strings.dart';

class TripPriceEstimate extends StatefulWidget {
  final double price;
  const TripPriceEstimate({super.key, required this.price});
  @override
  State<TripPriceEstimate> createState() => _TripPriceEstimateState();
}

class _TripPriceEstimateState extends State<TripPriceEstimate> {
  int people = 1;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text(context.tr('Number of people'))),
                IconButton(
                  onPressed: people > 1 ? () => setState(() => people--) : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('$people'),
                IconButton(
                  onPressed: people < 100
                      ? () => setState(() => people++)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            Text(
              '${context.tr('Estimated total')}: ${(people * widget.price).toStringAsFixed(2)} EGP',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(context.tr('Estimate only - no booking')),
          ],
        ),
      ),
    );
  }
}
