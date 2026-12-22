import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tripmate/models/trip_model.dart';
import 'package:tripmate/providers/trip_provider.dart';
import 'package:tripmate/screens/trips/trip_catalog.dart';
import 'package:tripmate/services/trip_service.dart';
import 'package:tripmate/theme/app_theme.dart';

class _FakeService implements TripService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final direction in TextDirection.values) {
    testWidgets('home catalog renders populated list in $direction', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final provider = TripProvider(service: _FakeService());
      addTearDown(provider.dispose);
      provider.catalog = [
        Trip(id: 'test', name: 'Nile Safari', destination: 'Cairo', country: 'Egypt',
          type: 'Nature', startDate: DateTime(2027, 1, 1), endDate: DateTime(2027, 1, 2),
          budget: 150, capacity: 15, bookedCount: 3),
      ];
      await tester.pumpWidget(ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(theme: AppTheme.light, home: Directionality(
          textDirection: direction,
          child: Scaffold(body: ListView(padding: const EdgeInsets.all(20),
            children: const [TripCatalog()])),
        )),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Nile Safari'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.textContaining('12 / 15'), findsOneWidget);
    });
  }
}
