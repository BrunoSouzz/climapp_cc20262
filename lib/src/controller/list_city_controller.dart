import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:climapp_cc20262/src/enums/enviroments_enum.dart';
import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:climapp_cc20262/src/services/device_info_service.dart';
import 'package:climapp_cc20262/src/services/weather_cache_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

enum LoadStatus { loading, success, noInternet, error }

class CityForecastFetchResult {
  const CityForecastFetchResult({
    required this.model,
    required this.isOffline,
    this.updatedAt,
  });

  final WeatherForecastModel model;
  final bool isOffline;
  final DateTime? updatedAt;
}

class ListCityController extends ChangeNotifier {
  ListCityController({
    DeviceInfoService? deviceInfoService,
    WeatherCacheService? cacheService,
    Future<bool> Function()? offlineChecker,
    Future<List<WeatherForecastModel>> Function()? citiesFetcher,
  }) : this._(
         deviceInfoService: deviceInfoService,
         cacheService: cacheService,
         offlineChecker: offlineChecker,
         citiesFetcher: citiesFetcher,
       );

  ListCityController._({
    DeviceInfoService? deviceInfoService,
    WeatherCacheService? cacheService,
    this._offlineChecker,
    this._citiesFetcher,
  }) : _deviceInfoService = deviceInfoService ?? DeviceInfoService(),
       _cacheService = cacheService ?? WeatherCacheService();

  final DeviceInfoService _deviceInfoService;
  final WeatherCacheService _cacheService;
  final Future<bool> Function()? _offlineChecker;
  final Future<List<WeatherForecastModel>> Function()? _citiesFetcher;

  List<WeatherForecastModel> allCities = [];
  List<WeatherForecastModel> filteredCities = [];

  LoadStatus status = LoadStatus.loading;
  String? errorMessage;

  bool isOfflineMode = false;
  bool isUsingCachedData = false;
  DateTime? lastUpdatedAt;

  DeviceCountryResult? deviceCountryResult;
  String get deviceCountry => deviceCountryResult?.displayLabel ?? '';

  bool get isLoading => status == LoadStatus.loading;

  final listCitySearch = [
    'Aracaju,SE',
    'Itabaiana,SE',
    'Salvador,BA',
    'Curitiba,PR',
  ];

  static const _requestTimeout = Duration(seconds: 10);

  String _query = '';
  bool _requesting = false;
  bool _disposed = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  void startMonitoring() {
    _connectivitySub ??= Connectivity().onConnectivityChanged.listen((results) {
      final online = !results.contains(ConnectivityResult.none);
      if (!online) {
        if (!isOfflineMode) {
          isOfflineMode = true;
          notifyListeners();
        }
        return;
      }

      if (status == LoadStatus.noInternet ||
          isOfflineMode ||
          isUsingCachedData) {
        loadCities();
      }
    });
  }

  Future<bool> _isOffline() async {
    if (_offlineChecker != null) {
      return _offlineChecker();
    }
    final results = await Connectivity().checkConnectivity();
    return results.contains(ConnectivityResult.none);
  }

  Future<void> loadDeviceCountry() async {
    deviceCountryResult = await _deviceInfoService.getDeviceCountryDetails();
    notifyListeners();
  }

  Future<void> loadCities() async {
    if (_requesting) return;
    _requesting = true;

    if (allCities.isEmpty) {
      status = LoadStatus.loading;
    }
    errorMessage = null;
    notifyListeners();

    try {
      // Busca país via MethodChannel nativo sem interromper o carregamento em caso de indisponibilidade.
      deviceCountryResult ??= await _deviceInfoService
          .getDeviceCountryDetails();

      if (await _isOffline()) {
        await _loadFromCacheOrNoInternet();
        return;
      }

      isOfflineMode = false;
      final fetched = await (_citiesFetcher != null
          ? _citiesFetcher()
          : getWeatherForecast());
      await _cacheService.saveCities(fetched);
      allCities = fetched;
      _applyFilter();
      lastUpdatedAt = DateTime.now();
      isUsingCachedData = false;
      status = LoadStatus.success;
    } on SocketException {
      await _loadFromCacheOrNoInternet();
    } on TimeoutException {
      await _loadFromCacheOrNoInternet();
    } on http.ClientException {
      await _loadFromCacheOrNoInternet();
    } catch (e) {
      debugPrint('Erro ao carregar cidades: $e');
      if (allCities.isEmpty) {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        status = LoadStatus.error;
      }
    } finally {
      _requesting = false;
      notifyListeners();
    }
  }

  Future<void> _loadFromCacheOrNoInternet() async {
    isOfflineMode = true;
    final cached = await _cacheService.loadCities();
    if (cached != null && cached.cities.isNotEmpty) {
      allCities = cached.cities;
      _applyFilter();
      lastUpdatedAt = cached.updatedAt;
      isUsingCachedData = true;
      status = LoadStatus.success;
    } else {
      isUsingCachedData = false;
      status = LoadStatus.noInternet;
    }
  }

  void filterCities(String query) {
    _query = query;
    _applyFilter();
    notifyListeners();
  }

  void _applyFilter() {
    if (_query.isEmpty) {
      filteredCities = List.from(allCities);
    } else {
      final q = _query.toLowerCase();
      filteredCities = allCities
          .where((city) => city.cityName.toLowerCase().contains(q))
          .toList();
    }
  }

  Future<List<WeatherForecastModel>> getWeatherForecast() async {
    final List<WeatherForecastModel> listCity = [];
    for (final city in listCitySearch) {
      listCity.add(await fetchCityForecast(city));
    }
    return listCity;
  }

  /// Busca a previsão completa de uma cidade específica na API HG Brasil.
  static Future<WeatherForecastModel> fetchCityForecast(String city) async {
    const enumEnv = EnviromentEnum.constants;

    if (enumEnv.API_KEY.isEmpty) {
      throw Exception(
        'Chave da API não informada. Configure API_KEY no arquivo .env.',
      );
    }

    final uri = Uri.parse(enumEnv.API_BASE_URL).replace(
      queryParameters: {'key': enumEnv.API_KEY, 'city_name': city},
    );

    final response = await http.get(uri).timeout(_requestTimeout);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final body = jsonDecode(utf8.decode(response.bodyBytes));

      if (body['valid_key'] == false) {
        throw Exception('Chave da API HG Brasil inválida');
      }
      final results = body['results'];
      if (results == null) {
        throw Exception('Resposta da API sem dados para $city');
      }
      return WeatherForecastModel.fromJson(results);
    }

    throw Exception('Erro ao carregar dados (HTTP ${response.statusCode})');
  }

  /// Busca a previsão de uma cidade com fallback automático para cache offline.
  static Future<CityForecastFetchResult> fetchCityForecastWithCache(
    String city, {
    WeatherCacheService? cacheService,
    Future<WeatherForecastModel> Function(String city)? fetcher,
    Future<bool> Function()? offlineChecker,
  }) async {
    final cache = cacheService ?? WeatherCacheService();
    final isOffline = offlineChecker != null
        ? await offlineChecker()
        : (await Connectivity().checkConnectivity()).contains(
            ConnectivityResult.none,
          );

    if (isOffline) {
      final cached = await cache.getCachedCity(city);
      if (cached != null) {
        return CityForecastFetchResult(
          model: cached.city,
          isOffline: true,
          updatedAt: cached.updatedAt,
        );
      }
      throw const SocketException('Sem conexão com a internet');
    }

    try {
      final model = await (fetcher ?? fetchCityForecast)(city);
      final now = DateTime.now();
      await cache.saveCity(model, savedAt: now);
      return CityForecastFetchResult(
        model: model,
        isOffline: false,
        updatedAt: now,
      );
    } on SocketException {
      final cached = await cache.getCachedCity(city);
      if (cached != null) {
        return CityForecastFetchResult(
          model: cached.city,
          isOffline: true,
          updatedAt: cached.updatedAt,
        );
      }
      rethrow;
    } on TimeoutException {
      final cached = await cache.getCachedCity(city);
      if (cached != null) {
        return CityForecastFetchResult(
          model: cached.city,
          isOffline: true,
          updatedAt: cached.updatedAt,
        );
      }
      rethrow;
    } on http.ClientException {
      final cached = await cache.getCachedCity(city);
      if (cached != null) {
        return CityForecastFetchResult(
          model: cached.city,
          isOffline: true,
          updatedAt: cached.updatedAt,
        );
      }
      rethrow;
    }
  }

  @override
  void notifyListeners() {
    // Evita erro se a requisição terminar depois do dispose da tela.
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _connectivitySub?.cancel();
    super.dispose();
  }
}
