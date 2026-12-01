import 'dart:async';

import 'package:climapp_cc20262/src/controller/list_city_controller.dart';
import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:climapp_cc20262/src/widgets/weather_visuals.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

class WeatherCityScreen extends StatefulWidget {
  const WeatherCityScreen({
    required this.weatherForecastModel,
    this.isOffline = false,
    this.lastUpdatedAt,
    this.enableConnectivityListener = true,
    this.onRefreshForecast,
    super.key,
  });

  final WeatherForecastModel weatherForecastModel;
  final bool isOffline;
  final DateTime? lastUpdatedAt;
  final bool enableConnectivityListener;
  final Future<CityForecastFetchResult> Function(String city)? onRefreshForecast;

  @override
  State<WeatherCityScreen> createState() => _WeatherCityScreenState();
}

class _WeatherCityScreenState extends State<WeatherCityScreen> {
  final CarouselController _controller = CarouselController();

  late WeatherForecastModel _model;
  late bool _isOffline;
  DateTime? _lastUpdatedAt;
  bool _isRefreshing = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  @override
  void initState() {
    super.initState();
    _model = widget.weatherForecastModel;
    _isOffline = widget.isOffline;
    _lastUpdatedAt = widget.lastUpdatedAt;

    if (widget.enableConnectivityListener) {
      _checkInitialConnectivity();
      _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
        if (!mounted) return;
        final offline = results.contains(ConnectivityResult.none);
        if (offline != _isOffline) {
          setState(() => _isOffline = offline);
        }
      });
    }
  }

  Future<void> _checkInitialConnectivity() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (!mounted) return;
      final offline = results.contains(ConnectivityResult.none);
      if (offline != _isOffline) {
        setState(() => _isOffline = offline);
      }
    } catch (_) {
      // Ignora em ambientes sem plugin de conectividade (ex.: testes).
    }
  }

  Future<void> _refreshForecast() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);

    try {
      final result =
          await (widget.onRefreshForecast?.call(_model.city) ??
              ListCityController.fetchCityForecastWithCache(_model.city));

      if (!mounted) return;
      setState(() {
        _model = result.model;
        _isOffline = result.isOffline;
        _lastUpdatedAt = result.updatedAt ?? _lastUpdatedAt;
      });

      if (result.isOffline) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Modo offline: mantendo a previsão salva localmente.',
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível atualizar agora. Exibindo dados salvos.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = _model;
    final hasForecast = model.forecast.isNotEmpty;
    final updatedLabel = WeatherVisuals.formatUpdatedAt(_lastUpdatedAt);

    return Scaffold(
      extendBody: true,
      backgroundColor: const Color(0xFF05051F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF00457D),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: Text(
          model.cityName,
          style: const TextStyle(color: Colors.white, fontSize: 24),
        ),
        actions: [
          if (_isRefreshing)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            )
          else
            IconButton(
              onPressed: _refreshForecast,
              tooltip: 'Atualizar previsão',
              icon: const Icon(Icons.refresh, color: Colors.white),
            ),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF00457D), Color(0xFF05051F)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isOffline) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.amberAccent.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          color: Colors.amberAccent,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            updatedLabel.isNotEmpty
                                ? 'Modo offline • Previsão salva em $updatedLabel'
                                : 'Modo offline • Exibindo previsão salva localmente',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: Color(0xFF4463D5),
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Hoje: ${model.date}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      WeatherConditionGraphic(
                        conditionSlug: model.conditionSlug,
                        size: 100,
                        isOffline: _isOffline,
                      ),
                      Text(
                        '${model.temp}°',
                        style: const TextStyle(
                          fontSize: 50,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        model.description,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          const Icon(
                            Icons.thermostat,
                            color: Colors.redAccent,
                            size: 33,
                          ),
                          const Text(
                            'Min/Max:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 21,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              hasForecast
                                  ? '${model.forecast[0].min}°/${model.forecast[0].max}°'
                                  : '--',
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontSize: 21),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _WeatherMetricTile(
                              icon: Icons.water_drop_outlined,
                              label: 'Umidade',
                              value: '${model.humidity}%',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _WeatherMetricTile(
                              icon: Icons.air_rounded,
                              label: 'Vento',
                              value: model.windSpeedy,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (hasForecast)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: CarouselView(
                      controller: _controller,
                      itemExtent: 200,
                      shrinkExtent: 200,
                      children: List<Widget>.generate(
                        model.forecast.length,
                        (int index) {
                          final item = model.forecast[index];
                          return Container(
                            padding: const EdgeInsets.all(16.0),
                            decoration: BoxDecoration(
                              color: const Color(0xFF05051F)
                                  .withValues(alpha: 0.85),
                              borderRadius: const BorderRadius.all(
                                Radius.circular(15),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  item.weekday,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '(${item.date})',
                                  style: const TextStyle(fontSize: 15),
                                ),
                                MoonPhaseGraphic(
                                  moonPhase: item.moonPhase,
                                  size: 56,
                                  isOffline: _isOffline,
                                ),
                                Text(
                                  WeatherVisuals.moonPhaseLabel(item.moonPhase),
                                  textAlign: TextAlign.center,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white70,
                                  ),
                                ),
                                Text(
                                  '${item.min}/${item.max}°',
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeatherMetricTile extends StatelessWidget {
  const _WeatherMetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x2205051F),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
