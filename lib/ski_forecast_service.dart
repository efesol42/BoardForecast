import 'dart:convert';

import 'package:http/http.dart' as http;

/// Represents a single day's ski forecast for a resort.
class SkiDailyForecast {
  final DateTime date;
  final double windSpeedMaxKmh; // max daily wind at 10 m (km/h)
  final double? snowDepthCm; // snow depth in cm (can be null)
  final int weatherCode; // WMO code

  SkiDailyForecast({
    required this.date,
    required this.windSpeedMaxKmh,
    required this.snowDepthCm,
    required this.weatherCode,
  });
}

class SkiResort {
  final String id;
  final String name;
  final int merkezId;
  final int gunlukIstNo;
  final int karIstNo; // istNo used by the sondurumlar/kar snow endpoint
  final double lat;
  final double lon;

  const SkiResort({
    required this.id,
    required this.name,
    required this.merkezId,
    required this.gunlukIstNo,
    required this.karIstNo,
    required this.lat,
    required this.lon,
  });
}

class SkiResorts {
  static const uludag = SkiResort(
    id: 'uludag',
    name: 'Uludağ',
    merkezId: 91618,
    gunlukIstNo: 91618,
    karIstNo: 17676,
    lat: 40.1075,
    lon: 29.129,
  );
  
  static const kartalkaya = SkiResort(
    id: 'kartalkaya',
    name: 'Kartalkaya',
    merkezId: 91410,
    gunlukIstNo: 18174,
    karIstNo: 18174,
    lat: 40.5906,
    lon: 31.8039,
  );

  static const values = [uludag, kartalkaya];
}

/// Service responsible for fetching ski-related weather data from MGM.
class SkiForecastService {

  /// Fetch 7-day ski forecast for the given resort from MGM.
  ///
  /// Returns a list of [SkiDailyForecast] containing:
  /// - daily max wind at 10 m (km/h)
  /// - approximate snow depth per day (cm)
  /// - dominant weather WMO code
  Future<List<SkiDailyForecast>> fetch7DayForecast(SkiResort resort) async {
    const headers = {
      'Origin': 'https://www.mgm.gov.tr',
      'Referer': 'https://www.mgm.gov.tr/',
      'User-Agent':
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'
    };

    // 1. Fetch current snow depth from the dedicated snow endpoint.
    //    The generic sondurumlar?merkezid= returns -9999 for some resorts,
    //    but sondurumlar/kar reliably reports all ski station snow depths.
    final uriSnow = Uri.parse(
        'https://servis.mgm.gov.tr/web/sondurumlar/kar');
    final responseSnow = await http.get(uriSnow, headers: headers);

    double? currentSnowDepthCm;
    if (responseSnow.statusCode == 200) {
      final List<dynamic> allSnowStations = jsonDecode(responseSnow.body);
      for (final station in allSnowStations) {
        final stationMap = station as Map<String, dynamic>;
        if (stationMap['istNo'] == resort.karIstNo) {
          final num rawSnow = stationMap['karYukseklik'] as num? ?? -9999;
          if (rawSnow != -9999 && rawSnow > 0) {
            currentSnowDepthCm = rawSnow.toDouble();
          }
          break;
        }
      }
    }

    // 2. Fetch daily forecast
    final uriDaily = Uri.parse(
        'https://servis.mgm.gov.tr/web/tahminler/gunluk?istno=${resort.gunlukIstNo}');
    final responseDaily = await http.get(uriDaily, headers: headers);
    if (responseDaily.statusCode != 200) {
      throw Exception(
        'Failed to load ${resort.name} ski forecast (HTTP ${responseDaily.statusCode})',
      );
    }

    final List<dynamic> dataDailyList = jsonDecode(responseDaily.body);
    if (dataDailyList.isEmpty) {
      throw Exception('Invalid response from ski API: missing daily data');
    }

    final dataDaily = dataDailyList.first as Map<String, dynamic>;

    final List<SkiDailyForecast> result = <SkiDailyForecast>[];

    // MGM provides forecasts for Day 0 to Day 5. We will parse up to 6 days.
    for (var i = 0; i <= 5; i++) {
      final dateStr = dataDaily['tarihGun$i'] as String?;
      if (dateStr == null) continue;

      final DateTime date = DateTime.parse(dateStr);
      final double windSpeedMaxKmh =
          (dataDaily['ruzgarHizGun$i'] as num?)?.toDouble() ?? 0.0;
      final String iconStr = dataDaily['hadiseGun$i'] as String? ?? '';
      final int weatherCode = _mapMgmCodeToWmoCode(iconStr);

      result.add(
        SkiDailyForecast(
          date: date,
          windSpeedMaxKmh: windSpeedMaxKmh,
          // Propagate the latest snow depth for the card display
          snowDepthCm: currentSnowDepthCm,
          weatherCode: weatherCode,
        ),
      );
    }

    return result;
  }

  /// Fetch the historical snow depth from the past 7 days for the resort.
  /// 
  /// Returns a list of daily snow depths in cm.
  Future<List<double>> fetchHistoricalSnowDepth(SkiResort resort) async {
    final DateTime now = DateTime.now();
    final DateTime start = now.subtract(const Duration(days: 7));
    final String endDateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final String startDateStr = '${start.year}-${start.month.toString().padLeft(2, '0')}-${start.day.toString().padLeft(2, '0')}';

    final uri = Uri.parse(
        'https://archive-api.open-meteo.com/v1/archive?latitude=${resort.lat}&longitude=${resort.lon}&start_date=$startDateStr&end_date=$endDateStr&hourly=snow_depth&timezone=auto');

    final response = await http.get(uri);
    if (response.statusCode != 200) {
      throw Exception(
        'Failed to load historical snow depth (HTTP ${response.statusCode})',
      );
    }

    final Map<String, dynamic> data =
        jsonDecode(response.body) as Map<String, dynamic>;

    final hourly = data['hourly'] as Map<String, dynamic>?;
    if (hourly == null) {
      throw Exception('Invalid response from historical API: missing hourly');
    }

    final List<String> hourlyTimes =
        (hourly['time'] as List<dynamic>).cast<String>();
    final List<num?> hourlySnowDepthRaw =
        (hourly['snow_depth'] as List<dynamic>).cast<num?>();

    // Calculate daily max from the hourly data points
    final Map<String, double> maxByDate = <String, double>{};
    for (var i = 0;
        i < hourlyTimes.length && i < hourlySnowDepthRaw.length;
        i++) {
      final String time = hourlyTimes[i];
      if (time.length < 10) continue;
      final String dateKey = time.substring(0, 10);
      final num? depthNum = hourlySnowDepthRaw[i];
      if (depthNum != null) {
        final double depthCm = depthNum.toDouble() * 100;
        if (!maxByDate.containsKey(dateKey) || depthCm > maxByDate[dateKey]!) {
          maxByDate[dateKey] = depthCm;
        }
      }
    }

    // Sort to ensure chronical order and return values
    final List<String> sortedDates = maxByDate.keys.toList()..sort();
    return sortedDates.map((d) => maxByDate[d]!).toList();
  }

  int _mapMgmCodeToWmoCode(String icon) {
    switch (icon) {
      case 'K':    // Kar
      case 'YKY':  // Yoğun Kar Yağışlı
      case 'HKY':  // Hafif Kar Yağışlı
        return 71;
      case 'Y':    // Yağmurlu
      case 'SY':   // Sağanak Yağışlı
      case 'HSY':  // Hafif Sağanak Yağışlı
      case 'SG':   // Sağanak Geçişli
        return 61;
      case 'KKY':  // Karla Karışık Yağmur
        return 68;
      case 'SIS':  // Sisli
      case 'PUS':  // Puslu
        return 45;
      case 'CB':   // Çok Bulutlu
        return 3;
      case 'PB':   // Parçalı Bulutlu
        return 2;
      case 'A':    // Açık
      case 'AB':   // Az Bulutlu
      default:
        return 0; // Default clear sky
    }
  }
}
