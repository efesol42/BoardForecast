import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

void main() async {
  final url = 'https://weather.visualcrossing.com/VisualCrossingWebServices/rest/services/timeline/40.1075,29.129?unitGroup=metric&key=966MHVHLP6EMLNCMSL7N6686X';
  final res = await http.get(Uri.parse(url));
  File('vc_sample.json').writeAsStringSync(res.body);
  print('Done fetching');
}
