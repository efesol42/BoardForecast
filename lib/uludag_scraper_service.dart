import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

/// Scrapes current snow depth for Uludağ from uludaginfo.com (best-effort).
class UludagScraperService {
  static const _baseUrl = 'https://www.uludaginfo.com/';

  /// Fetch current snow depth (cm) shown on uludaginfo.com.
  ///
  /// Returns null if parsing fails or the value is not present.
  Future<double?> fetchCurrentSnowDepthCm() async {
    final uri = Uri.parse(_baseUrl);

    final response = await http.get(
      uri,
      headers: const {
        'User-Agent': 'weather_app/1.0 (Flutter)',
        'Accept':
            'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
      },
    );
    if (response.statusCode != 200) return null;

    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    final document = html_parser.parse(body);

    final rawText = document.body?.text ?? '';
    final normalized = rawText.replaceAll(RegExp(r'\s+'), ' ').trim();

    // Look for "Kar 158 cm" style segment.
    final match = RegExp(
      r'\bKar\b\s*([0-9]{1,4}(?:[.,][0-9]+)?)\s*cm\b',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (match == null) return null;

    final valueStr = match.group(1)?.replaceAll(',', '.');
    if (valueStr == null) return null;

    return double.tryParse(valueStr);
  }
}

