import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:climapp_cc20262/src/controller/list_city_controller.dart';
import 'package:climapp_cc20262/src/models/forecast_model.dart';
import 'package:climapp_cc20262/src/models/region_weather_model.dart';
import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:climapp_cc20262/src/screens/list_city_screen.dart';
import 'package:climapp_cc20262/src/screens/weather_city_screen.dart';
import 'package:climapp_cc20262/src/services/device_info_service.dart';
import 'package:climapp_cc20262/src/services/notification_service.dart';
import 'package:climapp_cc20262/src/services/weather_cache_service.dart';
import 'package:climapp_cc20262/src/widgets/floating_compass_widget.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHttpHeaders implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void forEach(void Function(String name, List<String> values) action) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeHttpClientRequest();

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeHttpClientRequest();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientRequest implements HttpClientRequest {
  final HttpHeaders _headers = _FakeHttpHeaders();

  @override
  HttpHeaders get headers => _headers;

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse();

  @override
  Future<void> addStream(Stream<List<int>> stream) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  static final List<int> _svgBytes = utf8.encode(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"></svg>',
  );

  final HttpHeaders _headers = _FakeHttpHeaders();

  @override
  int get statusCode => 200;

  @override
  String get reasonPhrase => 'OK';

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  bool get persistentConnection => false;

  @override
  HttpHeaders get headers => _headers;

  @override
  int get contentLength => _svgBytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_svgBytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

WeatherForecastModel _sampleCity({
  String city = 'Aracaju, SE',
  String cityName = 'Aracaju',
  int temp = 28,
}) {
  return WeatherForecastModel(
    temp: temp,
    date: '25/11',
    time: '12:00',
    conditionCode: '27',
    description: 'Ensolarado',
    currently: 'dia',
    city: city,
    imgId: '27',
    humidity: 65,
    cloudiness: 10,
    rain: 0,
    windSpeedy: '12 km/h',
    windDirection: 90,
    windCardinal: 'L',
    sunrise: '05:10 am',
    sunset: '05:35 pm',
    moonPhase: 'full',
    conditionSlug: 'clear_day',
    cityName: cityName,
    timezone: '-03:00',
    forecast: [
      ForecastModel(
        date: '25/11',
        weekday: 'Ter',
        max: 30,
        min: 23,
        humidity: 65,
        cloudiness: 10,
        rain: 0,
        rainProbability: 10,
        windSpeedy: '12 km/h',
        sunrise: '05:10 am',
        sunset: '05:35 pm',
        moonPhase: 'full',
        description: 'Ensolarado',
        condition: 'clear_day',
      ),
    ],
  );
}

class _FakeListCityController extends ListCityController {
  _FakeListCityController({
    required DeviceCountryResult countryResult,
    bool offline = false,
  }) : super(deviceInfoService: DeviceInfoService()) {
    deviceCountryResult = countryResult;
    status = LoadStatus.success;
    isOfflineMode = offline;
    lastUpdatedAt = offline ? DateTime(2026, 12, 1, 14, 30) : null;
    allCities = [
      _sampleCity(city: 'Aracaju, SE', cityName: 'Aracaju', temp: 28),
      _sampleCity(city: 'Curitiba, PR', cityName: 'Curitiba', temp: 19),
    ];
    filteredCities = List.from(allCities);
  }

  @override
  void startMonitoring() {}

  @override
  Future<void> loadCities() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const deviceChannel = MethodChannel('br.dev.yago.climapp/device');

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(deviceChannel, (call) async {
          if (call.method == 'getDeviceCountry') return 'br';
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(deviceChannel, null);
  });

  group('DeviceInfoService MethodChannel', () {
    test('retorna país do dispositivo quando canal nativo responde', () async {
      final service = DeviceInfoService();
      final result = await service.getDeviceCountryDetails();

      expect(result.isAvailable, isTrue);
      expect(result.countryCode, 'BR');
      expect(result.displayLabel, 'BR (Brasil)');
    });

    test('retorna fallback tranquilo em caso de PlatformException', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(deviceChannel, (call) async {
            throw PlatformException(
              code: 'COUNTRY_UNAVAILABLE',
              message: 'Não foi possível identificar o país do dispositivo.',
            );
          });

      final service = DeviceInfoService();
      final result = await service.getDeviceCountryDetails();

      expect(result.isAvailable, isFalse);
      expect(result.countryCode, 'Não identificado');
      expect(
        result.displayLabel,
        'Não foi possível identificar o país do dispositivo.',
      );
    });
  });

  group('WeatherCacheService & ListCityController Offline', () {
    test('salva e carrega lista e cidade individual em cache', () async {
      final cache = WeatherCacheService();
      final aracaju = _sampleCity(city: 'Aracaju, SE', cityName: 'Aracaju');
      final salvador = _sampleCity(
        city: 'Salvador, BA',
        cityName: 'Salvador',
        temp: 30,
      );

      await cache.saveCities([aracaju, salvador]);

      final loadedList = await cache.loadCities();
      expect(loadedList, isNotNull);
      expect(loadedList!.cities.length, 2);
      expect(loadedList.cities.first.cityName, 'Aracaju');

      final singleByFull = await cache.getCachedCity('Salvador, BA');
      expect(singleByFull, isNotNull);
      expect(singleByFull!.city.temp, 30);

      final singleByShort = await cache.getCachedCity('Aracaju');
      expect(singleByShort, isNotNull);
      expect(singleByShort!.city.cityName, 'Aracaju');
    });

    test('carrega lista salva localmente e filtra quando offline', () async {
      var offline = false;
      final cache = WeatherCacheService();
      final controller = ListCityController(
        cacheService: cache,
        offlineChecker: () async => offline,
        citiesFetcher: () async => [
          _sampleCity(city: 'Aracaju, SE', cityName: 'Aracaju', temp: 29),
          _sampleCity(city: 'Curitiba, PR', cityName: 'Curitiba', temp: 18),
        ],
      );

      // Primeiro carregamento online: popula o cache
      await controller.loadCities();
      expect(controller.status, LoadStatus.success);
      expect(controller.isOfflineMode, isFalse);
      expect(controller.filteredCities.length, 2);

      // Simula perda de conexão com um novo controller usando o mesmo cache
      offline = true;
      final offlineController = ListCityController(
        cacheService: cache,
        offlineChecker: () async => true,
      );

      await offlineController.loadCities();
      expect(offlineController.status, LoadStatus.success);
      expect(offlineController.isOfflineMode, isTrue);
      expect(offlineController.isUsingCachedData, isTrue);
      expect(offlineController.filteredCities.length, 2);

      // Filtro continua funcionando offline
      offlineController.filterCities('curi');
      expect(offlineController.filteredCities.length, 1);
      expect(offlineController.filteredCities.first.cityName, 'Curitiba');
    });

    test('exibe noInternet quando offline e sem cache salvo', () async {
      final controller = ListCityController(
        cacheService: WeatherCacheService(),
        offlineChecker: () async => true,
      );

      await controller.loadCities();
      expect(controller.status, LoadStatus.noInternet);
    });

    test('fetchCityForecastWithCache usa cache quando offline', () async {
      final cache = WeatherCacheService();
      await cache.saveCity(
        _sampleCity(city: 'Aracaju, SE', cityName: 'Aracaju', temp: 31),
      );

      final result = await ListCityController.fetchCityForecastWithCache(
        'Aracaju, SE',
        cacheService: cache,
        offlineChecker: () async => true,
      );

      expect(result.isOffline, isTrue);
      expect(result.model.cityName, 'Aracaju');
      expect(result.model.temp, 31);
    });
  });

  group('RegionWeatherModel & Bússola', () {
    test('interpreta resposta Open-Meteo e diferencia perto/longe', () {
      final nearby = RegionWeatherModel.fromOpenMeteoJson(
        {
          'current': {
            'temperature_2m': 29.4,
            'relative_humidity_2m': 68,
            'weather_code': 0,
            'wind_speed_10m': 14.2,
          },
        },
        id: 'near_1',
        regionName: 'Aracaju, SE',
        position: const LatLng(-10.9472, -37.0731),
        distanceKm: 4.5,
      );

      final far = RegionWeatherModel.fromOpenMeteoJson(
        {
          'current': {
            'temperature_2m': 19.0,
            'relative_humidity_2m': 80,
            'weather_code': 61,
            'wind_speed_10m': 22.0,
          },
        },
        id: 'far_1',
        regionName: 'Curitiba, PR',
        position: const LatLng(-25.4284, -49.2733),
        distanceKm: 2050,
      );

      expect(nearby.isNearby, isTrue);
      expect(nearby.proximityLabel, 'Perto');
      expect(nearby.description, 'Céu limpo');

      expect(far.isNearby, isFalse);
      expect(far.proximityLabel, 'Longe');
      expect(far.description, 'Chuva');
      expect(far.distanceLabel, '2050 km');
    });

    testWidgets('FloatingCompassWidget exibe direção e graus da bússola', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(child: FloatingCompassWidget(heading: 90)),
          ),
        ),
      );

      expect(find.text('N'), findsOneWidget);
      expect(find.text('90° L'), findsOneWidget);
    });
  });

  group('UI: ListCityScreen, WeatherCityScreen e Notificações', () {
    testWidgets('exibe país do dispositivo, filtro e botão de mapa via Provider', (
      tester,
    ) async {
      await HttpOverrides.runZoned(() async {
        final fakeController = _FakeListCityController(
          countryResult: const DeviceCountryResult(
            countryCode: 'BR',
            isAvailable: true,
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<ListCityController>.value(
            value: fakeController,
            child: const MaterialApp(home: ListCityScreen()),
          ),
        );
        await tester.pump();

        expect(find.text('País do dispositivo: BR (Brasil)'), findsOneWidget);
        expect(find.text('Aracaju'), findsOneWidget);
        expect(find.text('Curitiba'), findsOneWidget);
        expect(find.text('Ver mapa'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'Ara');
        await tester.pump();

        expect(
          find.descendant(
            of: find.byType(ListView),
            matching: find.text('Aracaju'),
          ),
          findsOneWidget,
        );
        expect(find.text('Curitiba'), findsNothing);
      }, createHttpClient: (_) => _FakeHttpClient());
    });

    testWidgets('exibe banner offline e cidades em cache na tela principal', (
      tester,
    ) async {
      final fakeController = _FakeListCityController(
        countryResult: const DeviceCountryResult(
          countryCode: 'BR',
          isAvailable: true,
        ),
        offline: true,
      );

      await tester.pumpWidget(
        MaterialApp(home: ListCityScreen(controller: fakeController)),
      );
      await tester.pump();

      expect(find.text('País do dispositivo: BR (Brasil)'), findsOneWidget);
      expect(find.textContaining('Modo offline'), findsOneWidget);
      expect(find.text('Aracaju'), findsOneWidget);
    });

    testWidgets('exibe mensagem tranquila quando país não está disponível', (
      tester,
    ) async {
      await HttpOverrides.runZoned(() async {
        final fakeController = _FakeListCityController(
          countryResult: const DeviceCountryResult(
            countryCode: 'Não identificado',
            isAvailable: false,
            errorMessage: 'País do dispositivo indisponível no momento.',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(home: ListCityScreen(controller: fakeController)),
        );
        await tester.pump();

        expect(
          find.text(
            'País do dispositivo: País do dispositivo indisponível no momento.',
          ),
          findsOneWidget,
        );
      }, createHttpClient: (_) => _FakeHttpClient());
    });

    testWidgets('WeatherCityScreen funciona offline com detalhes e ícones locais', (
      tester,
    ) async {
      final city = _sampleCity(city: 'Aracaju, SE', cityName: 'Aracaju');

      await tester.pumpWidget(
        MaterialApp(
          home: WeatherCityScreen(
            weatherForecastModel: city,
            isOffline: true,
            lastUpdatedAt: DateTime(2026, 12, 1, 14, 30),
            enableConnectivityListener: false,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Aracaju'), findsOneWidget);
      expect(find.textContaining('Modo offline'), findsOneWidget);
      expect(find.text('28°'), findsOneWidget);
      expect(find.text('Ensolarado'), findsOneWidget);
      expect(find.text('23°/30°'), findsOneWidget);
      expect(find.text('65%'), findsOneWidget);
      expect(find.text('Lua Cheia'), findsOneWidget);
    });

    testWidgets('exibe notificação push em foreground via SnackBar', (
      tester,
    ) async {
      final notificationService = NotificationService();

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: notificationService.navigatorKey,
          scaffoldMessengerKey: notificationService.scaffoldMessengerKey,
          home: const Scaffold(body: SizedBox.shrink()),
        ),
      );

      const message = RemoteMessage(
        notification: RemoteNotification(
          title: 'Alerta de Chuva',
          body: 'Chuva moderada prevista para Aracaju.',
        ),
        data: {'city': 'Aracaju,SE'},
      );

      notificationService.handleForegroundMessage(message);
      await tester.pump();

      expect(find.text('Alerta de Chuva'), findsOneWidget);
      expect(
        find.text('Chuva moderada prevista para Aracaju.'),
        findsOneWidget,
      );
      expect(find.text('Ver clima'), findsOneWidget);
    });

    testWidgets(
      'executa navegação pendente quando app abre a partir do estado terminated',
      (tester) async {
        final notificationService = NotificationService();

        const message = RemoteMessage(
          data: {'city': 'Aracaju,SE'},
        );

        // Simula toque antes da árvore de widgets estar montada
        notificationService.handleNotificationTap(message);

        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: notificationService.navigatorKey,
            onGenerateRoute: (settings) {
              if (settings.name == '/weather') {
                return MaterialPageRoute(
                  builder: (_) => Scaffold(
                    body: Text('Rota clima: ${settings.arguments}'),
                  ),
                );
              }
              return null;
            },
            home: const Scaffold(body: Text('Home')),
          ),
        );

        notificationService.consumePendingNavigation();
        await tester.pumpAndSettle();

        expect(find.text('Rota clima: Aracaju,SE'), findsOneWidget);
      },
    );
  });
}
