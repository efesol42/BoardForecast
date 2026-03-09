import 'package:flutter/material.dart';

class HourlyForecastItem extends StatelessWidget {
  final Map<String, dynamic>? data;
  final bool isSkiMode;
  final bool isDaily;

  const HourlyForecastItem({
    super.key,
    required this.data,
    required this.isSkiMode,
    this.isDaily = false,
  });

  @override
  Widget build(BuildContext context) {
    if (data == null) return const SizedBox.shrink();
    
    final currentSky = data!['weather'][0]['main'];
    final currentTemp = data!['main']['temp'];
    final windSpeed = data!['wind']['speed'];
    final String dtTxt = data!['dt_txt'];
    
    final time = isDaily 
        ? '${dtTxt.substring(8, 10)}/${dtTxt.substring(5, 7)}'
        : dtTxt.substring(11, 16);
        
    final iconCode = data!['weather'][0]['icon'];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOutCubic,
      width: 112, // Increased width to fit km/h string
      child: Card(
        elevation: 8,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Theme.of(context).colorScheme.primary.withAlpha(64),
              width: 1,
            ),
            gradient: const LinearGradient(
              colors: [
                Color(0xAA0B0E14),
                Color(0x660B0E14),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 6.0),
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeInOutCubic,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: isSkiMode ? 13 : 14,
                  letterSpacing: isSkiMode ? 1.0 : 1.2,
                  fontFamily: 'monospace',
                  color: Colors.white,
                ),
                child: Text(time),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeInOutCubic,
                width: isSkiMode ? 48 : 50,
                height: isSkiMode ? 48 : 50,
                child: iconCode == '01d' || iconCode == '01n'
                    ? Icon(
                        iconCode == '01d'
                            ? Icons.wb_sunny
                            : Icons.nightlight_round,
                        color: iconCode == '01d'
                            ? Colors.amber
                            : Colors.blueGrey[200],
                        size: isSkiMode ? 32 : 36,
                      )
                    : Image.network(
                        'https://openweathermap.org/img/wn/$iconCode@2x.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(Icons.error),
                      ),
              ),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeInOutCubic,
                style: TextStyle(
                  fontSize: isSkiMode ? 13 : 14,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'monospace',
                  color: Colors.white,
                ),
                child: Text('${(currentTemp).toStringAsFixed(1)}°'),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeInOutCubic,
                height: isSkiMode ? 3 : 4,
              ),
                Text(
                  currentSky,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xD9FFFFFF),
                    fontFamily: 'monospace',
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeInOutCubic,
                  alignment: Alignment.topCenter,
                  child: !isDaily
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 3),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.air,
                                  size: 10,
                                  color: Color(0xCCFFFFFF),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${((windSpeed as num) * 3.6).toStringAsFixed(1)} km/h',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xCCFFFFFF),
                                    fontFamily: 'monospace',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

