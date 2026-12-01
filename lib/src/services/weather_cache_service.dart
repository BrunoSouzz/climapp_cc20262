import 'dart:convert';

import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Resultado do carregamento de cidades armazenadas localmente.
class CachedCitiesResult {
  const CachedCitiesResult({
    required this.cities,
    this.updatedAt,
  });

  final List<WeatherForecastModel> cities;
  final DateTime? updatedAt;
}

/// Resultado da consulta de uma cidade específica no cache local.
class CachedCityResult {
  const CachedCityResult({
    required this.city,
    this.updatedAt,
  });

  final WeatherForecastModel city;
  final DateTime? updatedAt;
}

/// Serviço de persistência local para funcionamento offline da lista de cidades
/// e da tela de detalhes da previsão.
class WeatherCacheService {
  WeatherCacheService({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
           preferencesProvider ?? SharedPreferences.getInstance;

  static const String _citiesCacheKey = 'cached_weather_cities_v1';
  static const String _citiesUpdatedAtKey =
      'cached_weather_cities_updated_at_v1';
  static const String _cityDetailsMapKey = 'cached_weather_by_city_v1';

  final Future<SharedPreferences> Function() _preferencesProvider;

  /// Salva a lista completa de cidades e atualiza o índice individual por cidade.
  Future<void> saveCities(
    List<WeatherForecastModel> cities, {
    DateTime? savedAt,
  }) async {
    final prefs = await _preferencesProvider();
    final timestamp = (savedAt ?? DateTime.now()).toIso8601String();

    final encodedList = jsonEncode(cities.map((c) => c.toMap()).toList());
    await prefs.setString(_citiesCacheKey, encodedList);
    await prefs.setString(_citiesUpdatedAtKey, timestamp);

    final detailsMap = _readDetailsMap(prefs);
    for (final city in cities) {
      final entry = {'updated_at': timestamp, 'data': city.toMap()};
      detailsMap[_normalizeKey(city.city)] = entry;
      detailsMap[_normalizeKey(city.cityName)] = entry;
    }
    await prefs.setString(_cityDetailsMapKey, jsonEncode(detailsMap));
  }

  /// Salva ou atualiza os detalhes de uma cidade individual no cache local.
  Future<void> saveCity(
    WeatherForecastModel city, {
    DateTime? savedAt,
  }) async {
    final prefs = await _preferencesProvider();
    final timestamp = (savedAt ?? DateTime.now()).toIso8601String();

    final detailsMap = _readDetailsMap(prefs);
    final entry = {'updated_at': timestamp, 'data': city.toMap()};
    detailsMap[_normalizeKey(city.city)] = entry;
    detailsMap[_normalizeKey(city.cityName)] = entry;
    await prefs.setString(_cityDetailsMapKey, jsonEncode(detailsMap));
  }

  /// Carrega a lista de cidades em cache, ou retorna `null` se não houver dados.
  Future<CachedCitiesResult?> loadCities() async {
    try {
      final prefs = await _preferencesProvider();
      final raw = prefs.getString(_citiesCacheKey);
      if (raw == null || raw.isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;

      final cities = decoded
          .whereType<Map<String, dynamic>>()
          .map(WeatherForecastModel.fromJson)
          .toList();
      if (cities.isEmpty) return null;

      final updatedAtRaw = prefs.getString(_citiesUpdatedAtKey);
      final updatedAt = updatedAtRaw != null
          ? DateTime.tryParse(updatedAtRaw)
          : null;

      return CachedCitiesResult(cities: cities, updatedAt: updatedAt);
    } catch (_) {
      return null;
    }
  }

  /// Busca uma cidade específica no cache local (aceita "Aracaju,SE" ou "Aracaju").
  Future<CachedCityResult?> getCachedCity(String cityQuery) async {
    try {
      final prefs = await _preferencesProvider();
      final normalizedQuery = _normalizeKey(cityQuery);
      final shortQuery = _normalizeKey(cityQuery.split(',').first);

      final detailsMap = _readDetailsMap(prefs);
      final matched = detailsMap[normalizedQuery] ?? detailsMap[shortQuery];
      if (matched is Map<String, dynamic>) {
        final data = matched['data'];
        if (data is Map<String, dynamic>) {
          final updatedAtRaw = matched['updated_at']?.toString();
          return CachedCityResult(
            city: WeatherForecastModel.fromJson(data),
            updatedAt: updatedAtRaw != null
                ? DateTime.tryParse(updatedAtRaw)
                : null,
          );
        }
      }

      final cachedList = await loadCities();
      if (cachedList != null) {
        for (final city in cachedList.cities) {
          if (_normalizeKey(city.city) == normalizedQuery ||
              _normalizeKey(city.cityName) == shortQuery) {
            return CachedCityResult(
              city: city,
              updatedAt: cachedList.updatedAt,
            );
          }
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Map<String, dynamic> _readDetailsMap(SharedPreferences prefs) {
    final raw = prefs.getString(_cityDetailsMapKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      // Ignora cache corrompido e recria mapa limpo.
    }
    return {};
  }

  static String _normalizeKey(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }
}
