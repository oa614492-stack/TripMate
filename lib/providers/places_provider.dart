import 'package:flutter/foundation.dart';
import '../models/place_model.dart';
import '../services/places_service.dart';

class PlacesProvider extends ChangeNotifier {
  final PlacesService _service;
  PlacesProvider({PlacesService? service}) : _service = service ?? PlacesService();
  List<PlaceModel> places = [];
  bool loading = false;
  String? error;
  String city = 'Alexandria';
  String category = 'all';

  Future<void> search({String? cityName, String? selectedCategory}) async {
    if (cityName != null) city = cityName.trim();
    if (selectedCategory != null) category = selectedCategory;
    loading = true; error = null; notifyListeners();
    try { places = await _service.searchPlaces(city, category: category); }
    catch (e) { error = e.toString().replaceFirst('Exception: ', ''); places = []; }
    finally { loading = false; notifyListeners(); }
  }
  @override
  void dispose() { _service.dispose(); super.dispose(); }
}
