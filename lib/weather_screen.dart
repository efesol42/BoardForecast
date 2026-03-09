import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'hourly_forecast_item.dart';
import 'additional_info_item.dart';
import 'historical_snow_graph.dart';
import 'ski_forecast_service.dart';
import 'package:http/http.dart' as http;
import 'secrets.dart';
import 'package:geolocator/geolocator.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen>
    with SingleTickerProviderStateMixin {
  static const String _bgNormal = 'lib/assets/geralt_balcony.png';
  static const String _bgSki = 'lib/assets/geralt_board.png';

  bool _isSkiMode = false;
  SkiResort _selectedSkiResort = SkiResorts.uludag;
  Future<List<dynamic>>? _allDataFuture;

  late AnimationController _flameController;
  late Animation<double> _flameAnimation;

  @override
  void initState() {
    super.initState();
    _fetchAllData();

    _flameController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    _flameAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _flameController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _flameController.dispose();
    super.dispose();
  }

  void _toggleFlame() {
    if (_flameController.isCompleted) {
      _flameController.reverse();
    } else {
      _flameController.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Preload backgrounds to keep mode switching smooth.
    precacheImage(const AssetImage(_bgNormal), context);
    precacheImage(const AssetImage(_bgSki), context);
  }

  void _fetchAllData() {
    _allDataFuture = Future.wait([
      getCurrentWeather(),
      _getResortWeather(),
      _fetchSkiModeData(),
    ]);
  }

  Future<_SkiModeData> _fetchSkiModeData() async {
    final forecastsFuture = SkiForecastService().fetch7DayForecast(
      _selectedSkiResort,
    );
    final historyFuture = SkiForecastService().fetchHistoricalSnowDepth(
      _selectedSkiResort,
    );

    final forecasts = await forecastsFuture;
    final historicalSnow = await historyFuture;

    // Evaluate snow depth purely from the active MGM configuration bindings
    final scrapedSnowDepthCm = forecasts.isNotEmpty
        ? forecasts[0].snowDepthCm
        : null;

    return _SkiModeData(
      forecasts: forecasts,
      scrapedSnowDepthCm: scrapedSnowDepthCm,
      historicalSnow: historicalSnow,
    );
  }

  Future<Map<String, dynamic>> getCurrentWeather() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Konum servisleri kapalı.';
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Konum izni reddedildi.';
        }
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          distanceFilter: 100,
        ),
      );

      final res = await http.get(
        Uri.parse(
          'https://api.openweathermap.org/data/2.5/forecast?lat=${position.latitude}&lon=${position.longitude}&APPID=$openWeatherAPIKey&units=metric',
        ),
      );

      final data = jsonDecode(res.body);
      if (data['cod'] != '200') {
        throw 'Hata oluştu: ${data['message']}';
      }

      return data;
    } catch (e) {
      print('Hata: ${e.toString()}');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _getResortWeather() async {
    final lat = _selectedSkiResort.lat;
    final lon = _selectedSkiResort.lon;

    final res = await http.get(
      Uri.parse(
        'https://api.openweathermap.org/data/2.5/forecast?lat=$lat&lon=$lon&APPID=$openWeatherAPIKey&units=metric',
      ),
    );

    final data = jsonDecode(res.body);
    if (data is! Map<String, dynamic>) {
      throw '${_selectedSkiResort.name} hava verisi çözümlenemedi.';
    }
    if (data['cod'] != '200') {
      throw '${_selectedSkiResort.name} hata oluştu: ${data['message']}';
    }

    return data;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8.0, sigmaY: 8.0),
            child: Container(color: Colors.transparent),
          ),
        ),
        title: FutureBuilder<List<dynamic>>(
          future: _allDataFuture,
          builder: (context, snapshot) {
            String titleText = 'Weather';

            if (_isSkiMode) {
              return DropdownButton<SkiResort>(
                value: _selectedSkiResort,
                dropdownColor: Colors.black87,
                icon: const Icon(
                  Icons.keyboard_arrow_down,
                  color: Colors.white,
                ),
                underline: const SizedBox(),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  fontFamily: 'monospace',
                  fontSize: 20,
                  color: Colors.white,
                ),
                items: SkiResorts.values.map((resort) {
                  return DropdownMenuItem(
                    value: resort,
                    child: Text(resort.name),
                  );
                }).toList(),
                onChanged: (SkiResort? newValue) {
                  if (newValue != null && newValue != _selectedSkiResort) {
                    setState(() {
                      _selectedSkiResort = newValue;
                      _fetchAllData();
                    });
                  }
                },
              );
            } else if (snapshot.hasData) {
              final normalData = snapshot.data![0] as Map<String, dynamic>;
              final cityName = normalData['city']?['name'];
              titleText = cityName is String && cityName.isNotEmpty
                  ? cityName
                  : 'Weather';
            }

            return Text(
              titleText,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                fontFamily: 'monospace',
              ),
            );
          },
        ),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _fetchAllData();
              });
            },
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            onPressed: () {
              setState(() {
                _isSkiMode = !_isSkiMode;
              });
              _toggleFlame();
            },
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Icon(
                _isSkiMode ? Icons.snowboarding : Icons.cloud_outlined,
                key: ValueKey<bool>(_isSkiMode),
                color: _isSkiMode
                    ? theme.colorScheme.secondary
                    : theme.colorScheme.primary,
              ),
            ),
            tooltip: 'Toggle ski resorts mode',
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 1200),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final fade = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                );
                final scaleTween = Tween<double>(
                  begin: 1.03,
                  end: 1.0,
                ).chain(CurveTween(curve: Curves.easeOutCubic));

                return FadeTransition(
                  opacity: fade,
                  child: ScaleTransition(
                    scale: animation.drive(scaleTween),
                    child: child,
                  ),
                );
              },
              child: Image.asset(
                _isSkiMode ? _bgSki : _bgNormal,
                key: ValueKey<String>(_isSkiMode ? _bgSki : _bgNormal),
                fit: BoxFit.cover,
                alignment: Alignment.center,
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0x2E05070B), Color(0x9905070B)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 0.7, sigmaY: 0.7),
              child: Container(color: Colors.transparent),
            ),
          ),
          FutureBuilder<List<dynamic>>(
            future: _allDataFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator.adaptive(),
                );
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const SizedBox.shrink();
              }

              final normalData = snapshot.data![0] as Map<String, dynamic>;
              final resortData = snapshot.data![1] as Map<String, dynamic>;
              final skiModeData = snapshot.data![2] as _SkiModeData;

              final data = _isSkiMode ? resortData : normalData;
              final skiSnowDepthCm = skiModeData.scrapedSnowDepthCm;
              final skiWindSpeedKmh = skiModeData.forecasts.isNotEmpty
                  ? skiModeData.forecasts[0].windSpeedMaxKmh
                  : 0.0;

              final currentWeatherData = data['list'][0];
              final iconCode = currentWeatherData['weather'][0]['icon'];
              final currentTemp = currentWeatherData['main']['temp'];
              final currentSky = currentWeatherData['weather'][0]['main'];
              final kcurrentHumidity = currentWeatherData['main']['humidity'];
              final currentWind = currentWeatherData['wind']['speed'];
              final currentWindKmh = (currentWind as num) * 3.6;
              final currentPressure = currentWeatherData['main']['pressure'];

              // Extracted inline to prevent multiple scroll controller attachments.

              Widget content({double? skiSnowDepthCm}) {
                return SafeArea(
                  child: AnimatedPadding(
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.fastOutSlowIn,
                    padding: EdgeInsets.fromLTRB(
                      16,
                      _isSkiMode ? 8 : 10,
                      16,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          onTap: _toggleFlame,
                          child: AnimatedBuilder(
                            animation: _flameAnimation,
                            builder: (context, child) {
                              return CustomPaint(
                                foregroundPainter: FlameBorderPainter(
                                  progress: _flameAnimation.value,
                                  cornerRadius: 14.0,
                                ),
                                child: child,
                              );
                            },
                            child: Card(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: BackdropFilter(
                                  filter: ImageFilter.blur(
                                    sigmaX: 8,
                                    sigmaY: 8,
                                  ),
                                  child: Padding(
                                    padding: EdgeInsets.all(
                                      _isSkiMode ? 12.0 : 16.0,
                                    ),
                                    child: AnimatedCrossFade(
                                      duration: const Duration(
                                        milliseconds: 800,
                                      ),
                                      crossFadeState: _isSkiMode
                                          ? CrossFadeState.showFirst
                                          : CrossFadeState.showSecond,
                                      firstChild: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                Text(
                                                  '${(currentTemp).toStringAsFixed(1)}°C',
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    fontSize: 32,
                                                    fontWeight: FontWeight.w900,
                                                    letterSpacing: 1,
                                                    fontFamily: 'monospace',
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  currentSky,
                                                  textAlign: TextAlign.center,
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    letterSpacing: 1.2,
                                                    color: Color(0xEBFFFFFF),
                                                    fontFamily: 'monospace',
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          iconCode == '01d' || iconCode == '01n'
                                              ? Icon(
                                                  iconCode == '01d'
                                                      ? Icons.wb_sunny
                                                      : Icons.nightlight_round,
                                                  color: iconCode == '01d'
                                                      ? Colors.amber
                                                      : Colors.blueGrey[200],
                                                  size: 56,
                                                )
                                              : Image.network(
                                                  'https://openweathermap.org/img/wn/$iconCode@2x.png',
                                                  width: 56,
                                                  height: 56,
                                                  errorBuilder:
                                                      (
                                                        context,
                                                        error,
                                                        stackTrace,
                                                      ) => const Icon(
                                                        Icons.error,
                                                      ),
                                                ),
                                        ],
                                      ),
                                      secondChild: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              Text(
                                                '${(currentTemp).toStringAsFixed(1)}°C',
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontSize: 34,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 1,
                                                  fontFamily: 'monospace',
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              iconCode == '01d' ||
                                                      iconCode == '01n'
                                                  ? Icon(
                                                      iconCode == '01d'
                                                          ? Icons.wb_sunny
                                                          : Icons
                                                                .nightlight_round,
                                                      color: iconCode == '01d'
                                                          ? Colors.amber
                                                          : Colors
                                                                .blueGrey[200],
                                                      size: 56,
                                                    )
                                                  : Image.network(
                                                      'https://openweathermap.org/img/wn/$iconCode@2x.png',
                                                      width: 56,
                                                      height: 56,
                                                      errorBuilder:
                                                          (
                                                            context,
                                                            error,
                                                            stackTrace,
                                                          ) => const Icon(
                                                            Icons.error,
                                                          ),
                                                    ),
                                              const SizedBox(height: 4),
                                              Text(
                                                currentSky,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                  letterSpacing: 1.2,
                                                  color: Color(0xEBFFFFFF),
                                                  fontFamily: 'monospace',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 1000),
                          curve: Curves.fastOutSlowIn,
                          height: _isSkiMode ? 10 : 12,
                        ),
                        Text(
                          _isSkiMode
                              ? '5-DAY BOARD FORECAST'
                              : '5-DAY FORECAST',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                            color: Color(0xBFFFFFFF),
                            fontFamily: 'monospace',
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 1000),
                          curve: Curves.fastOutSlowIn,
                          height: _isSkiMode ? 14 : 16,
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 1000),
                          curve: Curves.fastOutSlowIn,
                          height: 160,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: 5,
                            itemBuilder: (context, index) {
                              final itemIndex = (index * 8).clamp(
                                0,
                                (data['list'] as List).length - 1,
                              );
                              return HourlyForecastItem(
                                data: data['list'][itemIndex],
                                isSkiMode: _isSkiMode,
                                isDaily: true,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              Widget buildStack({
                double? skiSnowDepthCm,
                double? skiWindSpeedKmhArg,
                List<double>? skiSnowHistory,
              }) {
                return Stack(
                  children: [
                    content(skiSnowDepthCm: skiSnowDepthCm),
                    DraggableScrollableSheet(
                      initialChildSize: 0.16,
                      minChildSize: 0.16,
                      maxChildSize: 0.7,
                      builder: (context, scrollController) {
                        return Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xB30B0E14),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(18),
                              topRight: Radius.circular(18),
                            ),
                            border: Border.all(
                              color: theme.colorScheme.primary.withAlpha(64),
                              width: 1,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x88000000),
                                blurRadius: 18,
                                offset: Offset(0, -6),
                              ),
                            ],
                          ),
                          child: SingleChildScrollView(
                            controller: scrollController,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Center(
                                  child: Container(
                                    width: 36,
                                    height: 4,
                                    margin: const EdgeInsets.only(bottom: 16),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withAlpha(80),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                                const Text(
                                  'ADDITIONAL INFO',
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    letterSpacing: 2,
                                    color: Color(0xBFFFFFFF),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                AnimatedCrossFade(
                                  duration: const Duration(milliseconds: 800),
                                  crossFadeState: _isSkiMode
                                      ? CrossFadeState.showFirst
                                      : CrossFadeState.showSecond,
                                  firstChild: Row(
                                    children: [
                                      Expanded(
                                        child: AdditionalInfoItem(
                                          icon: Icons.ac_unit,
                                          label: 'Snow depth',
                                          valueText: skiSnowDepthCm != null
                                              ? '${skiSnowDepthCm.toStringAsFixed(0)} cm'
                                              : '—',
                                          accentColor:
                                              theme.colorScheme.secondary,
                                        ),
                                      ),
                                      Expanded(
                                        child: AdditionalInfoItem(
                                          icon: Icons.air,
                                          label: 'Wind Max',
                                          valueText:
                                              skiWindSpeedKmhArg != null &&
                                                  skiWindSpeedKmhArg > 0
                                              ? '${skiWindSpeedKmhArg.toStringAsFixed(1)} km/h'
                                              : '${currentWindKmh.toStringAsFixed(1)} km/h',
                                          accentColor:
                                              theme.colorScheme.primary,
                                        ),
                                      ),
                                      Expanded(
                                        child: AdditionalInfoItem(
                                          icon: Icons.compress,
                                          label: 'Pressure',
                                          valueText:
                                              '${currentPressure.toStringAsFixed(0)} hPa',
                                          accentColor: theme.colorScheme.primary
                                              .withAlpha(230),
                                        ),
                                      ),
                                    ],
                                  ),
                                  secondChild: Row(
                                    children: [
                                      Expanded(
                                        child: AdditionalInfoItem(
                                          icon: Icons.water_drop,
                                          label: 'Humidity',
                                          valueText:
                                              '${kcurrentHumidity.toStringAsFixed(0)}%',
                                          accentColor:
                                              theme.colorScheme.secondary,
                                        ),
                                      ),
                                      Expanded(
                                        child: AdditionalInfoItem(
                                          icon: Icons.air,
                                          label: 'Wind',
                                          valueText:
                                              '${currentWindKmh.toStringAsFixed(1)} km/h',
                                          accentColor:
                                              theme.colorScheme.primary,
                                        ),
                                      ),
                                      Expanded(
                                        child: AdditionalInfoItem(
                                          icon: Icons.compress,
                                          label: 'Pressure',
                                          valueText:
                                              '${currentPressure.toStringAsFixed(0)} hPa',
                                          accentColor: theme.colorScheme.primary
                                              .withAlpha(64),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),
                                const Text(
                                  'HOURLY FORECAST (NEXT 24H)',
                                  style: TextStyle(
                                    fontFamily: 'monospace',
                                    letterSpacing: 2,
                                    color: Color(0xBFFFFFFF),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 160,
                                  child: ListView.builder(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: 8,
                                    itemBuilder: (context, index) {
                                      final itemList = data['list'] as List;
                                      final itemIndex = (index + 1).clamp(
                                        0,
                                        itemList.length - 1,
                                      );
                                      return HourlyForecastItem(
                                        data: itemList[itemIndex],
                                        isSkiMode: _isSkiMode,
                                        isDaily: false,
                                      );
                                    },
                                  ),
                                ),
                                if (_isSkiMode && skiSnowHistory != null)
                                  HistoricalSnowGraph(
                                    historicalSnow: skiSnowHistory,
                                    currentRealDepth: skiSnowDepthCm,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                );
              }

              return buildStack(
                skiSnowDepthCm: skiSnowDepthCm,
                skiWindSpeedKmhArg: skiWindSpeedKmh,
                skiSnowHistory: skiModeData.historicalSnow,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SkiModeData {
  final List<SkiDailyForecast> forecasts;
  final double? scrapedSnowDepthCm;
  final List<double>? historicalSnow;

  const _SkiModeData({
    required this.forecasts,
    required this.scrapedSnowDepthCm,
    required this.historicalSnow,
  });
}

class FlameBorderPainter extends CustomPainter {
  final double progress;
  final double cornerRadius;

  FlameBorderPainter({required this.progress, this.cornerRadius = 14.0});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0) return;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(cornerRadius),
    );

    final Path path = Path()..addRRect(rrect);
    final PathMetrics pathMetrics = path.computeMetrics();
    final PathMetric metric = pathMetrics.first;

    final double pathLength = metric.length;
    final double drawLength = pathLength * progress;

    // The length of the "flame" tail
    final double trailLength = 100.0;
    final double start = (drawLength - trailLength).clamp(0.0, pathLength);

    final Path extractedPath = metric.extractPath(start, drawLength);

    // To create a "pixel art" / 8-bit flame look, we will use a square stroke
    // and draw multiple layered paths with a dashed effect to look like
    // blocky pixel particles instead of a smooth vector line.

    final Paint outerGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12.0
      ..strokeCap = StrokeCap
          .square // Square caps for blocky look
      ..color = const Color(0xFFD84315)
          .withValues(alpha: 0.6) // Deep orange glow
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final Paint innerFire = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.square
      ..color = const Color(0xFFFDD835); // Yellow pixel core

    final Paint whiteHotCore = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.square
      ..color = const Color(0xFFFFF9C4); // White-hot pixel core

    // We can simulate pixelation by forcing the path to draw in chunks/dashes
    // rather than a continuous smooth line.
    final Path dashPath = _createDashedPath(extractedPath, 4.0, 1.0);

    canvas.drawPath(dashPath, outerGlow);
    canvas.drawPath(dashPath, innerFire);
    canvas.drawPath(dashPath, whiteHotCore);
  }

  Path _createDashedPath(Path source, double dashLength, double dashSpace) {
    final Path dashPath = Path();
    for (PathMetric metric in source.computeMetrics()) {
      double distance = 0.0;
      bool draw = true;
      while (distance < metric.length) {
        final double len = draw ? dashLength : dashSpace;
        if (draw) {
          dashPath.addPath(
            metric.extractPath(distance, distance + len),
            Offset.zero,
          );
        }
        distance += len;
        draw = !draw; // Toggle draw state to actually dash it
        // Randomize the dash spacing slightly to simulate flickering/uneven pixel fire
        if (!draw) {
          final double jitter = (distance % 3 == 0) ? 2.0 : 0.0;
          distance += jitter;
        }
      }
    }
    return dashPath;
  }

  @override
  bool shouldRepaint(covariant FlameBorderPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
