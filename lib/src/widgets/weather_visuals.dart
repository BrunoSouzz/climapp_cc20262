import 'package:climapp_cc20262/src/enums/enviroments_enum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Helpers visuais para renderizar ícones de clima e fases da lua tanto online
/// (SVG/PNG remotos) quanto offline (fallback vetorial local).
class WeatherVisuals {
  const WeatherVisuals._();

  static IconData conditionIcon(String slug) {
    switch (slug.trim().toLowerCase()) {
      case 'clear_day':
        return Icons.wb_sunny_rounded;
      case 'clear_night':
        return Icons.nights_stay_rounded;
      case 'cloud':
      case 'cloudly_day':
      case 'cloudly_night':
        return Icons.cloud_rounded;
      case 'rain':
        return Icons.umbrella_rounded;
      case 'storm':
        return Icons.thunderstorm_rounded;
      case 'fog':
        return Icons.foggy;
      case 'snow':
      case 'hail':
        return Icons.ac_unit_rounded;
      default:
        return Icons.wb_cloudy_rounded;
    }
  }

  static Color conditionColor(String slug) {
    switch (slug.trim().toLowerCase()) {
      case 'clear_day':
        return Colors.amberAccent;
      case 'clear_night':
        return const Color(0xFFB3C7FF);
      case 'cloud':
      case 'cloudly_day':
      case 'cloudly_night':
        return Colors.white70;
      case 'rain':
        return Colors.cyanAccent;
      case 'storm':
        return Colors.deepOrangeAccent;
      case 'fog':
        return Colors.blueGrey.shade200;
      case 'snow':
      case 'hail':
        return Colors.lightBlue.shade100;
      default:
        return const Color(0xFF7693FF);
    }
  }

  static String moonPhaseLabel(String moonPhase) {
    switch (moonPhase.trim().toLowerCase()) {
      case 'new':
        return 'Lua Nova';
      case 'waxing_crescent':
        return 'Crescente';
      case 'first_quarter':
        return 'Quarto Crescente';
      case 'waxing_gibbous':
        return 'Gibosa Crescente';
      case 'full':
        return 'Lua Cheia';
      case 'waning_gibbous':
        return 'Gibosa Minguante';
      case 'last_quarter':
        return 'Quarto Minguante';
      case 'waning_crescent':
        return 'Minguante';
      default:
        return moonPhase;
    }
  }

  static IconData moonPhaseIcon(String moonPhase) {
    switch (moonPhase.trim().toLowerCase()) {
      case 'new':
        return Icons.brightness_1_outlined;
      case 'full':
        return Icons.brightness_1_rounded;
      case 'waxing_crescent':
      case 'first_quarter':
      case 'waxing_gibbous':
        return Icons.brightness_2_rounded;
      case 'waning_gibbous':
      case 'last_quarter':
      case 'waning_crescent':
        return Icons.brightness_3_rounded;
      default:
        return Icons.nightlight_round;
    }
  }

  static String formatUpdatedAt(DateTime? updatedAt) {
    if (updatedAt == null) return '';
    final local = updatedAt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month às $hour:$minute';
  }
}

/// Renderiza o ícone da condição climática com fallback local imediato em modo offline.
class WeatherConditionGraphic extends StatelessWidget {
  const WeatherConditionGraphic({
    required this.conditionSlug,
    this.size = 36,
    this.isOffline = false,
    super.key,
  });

  final String conditionSlug;
  final double size;
  final bool isOffline;

  Widget _fallback() {
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Icon(
          WeatherVisuals.conditionIcon(conditionSlug),
          size: size * 0.85,
          color: WeatherVisuals.conditionColor(conditionSlug),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isOffline) {
      return _fallback();
    }

    const EnviromentEnum envEnum = EnviromentEnum.constants;
    return SvgPicture.network(
      '${envEnum.IMAGE_URL}$conditionSlug.svg',
      width: size,
      height: size,
      placeholderBuilder: (_) => _fallback(),
      errorBuilder: (_, _, _) => _fallback(),
    );
  }
}

/// Renderiza a imagem da fase da lua com fallback local em modo offline.
class MoonPhaseGraphic extends StatelessWidget {
  const MoonPhaseGraphic({
    required this.moonPhase,
    this.size = 60,
    this.isOffline = false,
    super.key,
  });

  final String moonPhase;
  final double size;
  final bool isOffline;

  Widget _fallback() {
    return SizedBox(
      height: size,
      width: size,
      child: Center(
        child: Icon(
          WeatherVisuals.moonPhaseIcon(moonPhase),
          size: size * 0.78,
          color: const Color(0xFFFFE082),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isOffline) {
      return _fallback();
    }

    const EnviromentEnum envEnum = EnviromentEnum.constants;
    return Image.network(
      '${envEnum.MOON_PHASE_URL}$moonPhase.png',
      height: size,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }
}
