import 'package:climapp_cc20262/src/controller/list_city_controller.dart';
import 'package:climapp_cc20262/src/screens/compass_map_screen.dart';
import 'package:climapp_cc20262/src/screens/weather_city_screen.dart';
import 'package:climapp_cc20262/src/widgets/city_tile_widget.dart';
import 'package:climapp_cc20262/src/widgets/nointernet_widget.dart';
import 'package:climapp_cc20262/src/widgets/weather_visuals.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ListCityScreen extends StatefulWidget {
  const ListCityScreen({this.controller, super.key});

  final ListCityController? controller;

  @override
  State<ListCityScreen> createState() => _ListCityScreenState();
}

class _ListCityScreenState extends State<ListCityScreen> {
  final TextEditingController textController = TextEditingController();
  late final ListCityController controller;
  bool _ownsController = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    if (widget.controller != null) {
      controller = widget.controller!;
      _ownsController = false;
      controller.startMonitoring();
      controller.loadCities();
      return;
    }

    final providedController = _tryReadProvider(context);
    if (providedController != null) {
      controller = providedController;
      _ownsController = false;
    } else {
      controller = ListCityController();
      _ownsController = true;
    }

    controller.startMonitoring();
    if (controller.allCities.isEmpty) {
      controller.loadCities();
    } else if (controller.deviceCountryResult == null) {
      controller.loadDeviceCountry();
    }
  }

  ListCityController? _tryReadProvider(BuildContext context) {
    try {
      return Provider.of<ListCityController>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  void dispose() {
    textController.dispose();
    if (_ownsController) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ListCityController>.value(
      value: controller,
      child: Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: const Color(0xFF7693FF),
          foregroundColor: Colors.black,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const CompassMapScreen()),
            );
          },
          label: const Text(
            'Ver mapa',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          icon: const Icon(Icons.explore),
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
            child: Consumer<ListCityController>(
              builder: (context, ctrl, _) {
                if (ctrl.status == LoadStatus.noInternet) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _DeviceCountryBanner(controller: ctrl),
                        Expanded(
                          child: NoInternetWidget(onRetry: ctrl.loadCities),
                        ),
                      ],
                    ),
                  );
                }
                if (ctrl.status == LoadStatus.error) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _DeviceCountryBanner(controller: ctrl),
                        Expanded(
                          child: GenericErrorWidget(
                            message: ctrl.errorMessage,
                            onRetry: ctrl.loadCities,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      const SizedBox(height: 9),
                      TextField(
                        style: const TextStyle(color: Colors.white),
                        controller: textController,
                        onChanged: ctrl.filterCities,
                        decoration: const InputDecoration(
                          fillColor: Color(0x15FFFFFF),
                          filled: true,
                          hintText: 'Digite uma cidade',
                          hintStyle: TextStyle(color: Colors.white),
                          suffixIcon: Icon(Icons.search, color: Colors.white),
                          border: OutlineInputBorder(
                            borderSide: BorderSide.none,
                            borderRadius: BorderRadius.all(Radius.circular(30)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _DeviceCountryBanner(controller: ctrl),
                      if (ctrl.isOfflineMode) ...[
                        const SizedBox(height: 8),
                        _OfflineBanner(
                          updatedAt: ctrl.lastUpdatedAt,
                          onRetry: ctrl.loadCities,
                        ),
                      ],
                      const SizedBox(height: 10),
                      Expanded(child: _buildList(ctrl)),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList(ListCityController ctrl) {
    if (ctrl.isLoading && ctrl.allCities.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (ctrl.filteredCities.isEmpty) {
      return const Center(
        child: Text(
          'Nenhuma cidade encontrada',
          style: TextStyle(color: Colors.white70, fontSize: 16),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: ctrl.loadCities,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: ctrl.filteredCities.length,
        itemBuilder: (context, index) {
          final city = ctrl.filteredCities[index];
          return CityTileWidget(
            cityName: city.cityName,
            icon: city.conditionSlug,
            temperature: city.temp,
            isOffline: ctrl.isOfflineMode,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => WeatherCityScreen(
                    weatherForecastModel: city,
                    isOffline: ctrl.isOfflineMode,
                    lastUpdatedAt: ctrl.lastUpdatedAt,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.updatedAt, required this.onRetry});

  final DateTime? updatedAt;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final formattedDate = WeatherVisuals.formatUpdatedAt(updatedAt);
    final subtitle = formattedDate.isNotEmpty
        ? 'Modo offline • Dados salvos em $formattedDate'
        : 'Modo offline • Exibindo dados salvos localmente';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, color: Colors.amberAccent, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              subtitle,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          IconButton(
            onPressed: onRetry,
            tooltip: 'Tentar atualizar',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.refresh, color: Colors.amberAccent, size: 18),
          ),
        ],
      ),
    );
  }
}

class _DeviceCountryBanner extends StatelessWidget {
  const _DeviceCountryBanner({required this.controller});

  final ListCityController controller;

  @override
  Widget build(BuildContext context) {
    final result = controller.deviceCountryResult;
    final String label = result == null
        ? 'Identificando país do dispositivo...'
        : 'País do dispositivo: ${result.displayLabel}';
    final bool available = result?.isAvailable ?? true;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0x15FFFFFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: available
              ? const Color(0xFF7693FF).withValues(alpha: 0.45)
              : Colors.white24,
        ),
      ),
      child: Row(
        children: [
          Icon(
            available ? Icons.public : Icons.info_outline_rounded,
            color: available ? const Color(0xFF7693FF) : Colors.white70,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: available ? Colors.white : Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
