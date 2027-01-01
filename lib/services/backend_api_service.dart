import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;
import 'package:http/http.dart' as http;
import 'package:essentiel/services/card_snapshot.dart';

/// Service to fetch data from the backend API
/// The backend API provides categories and questions from Google Sheets
/// without exposing credentials in the web or mobile builds
class BackendApiService {
  static const _requestTimeout = Duration(seconds: 30);

  final String baseUrl;

  BackendApiService({required this.baseUrl});

  /// Fetch the categories and questions
  /// Set [forceRefresh] to true to bypass cache and fetch fresh data from spreadsheet
  /// Set [bypassHttpCache] to make sure the answer is not one that the browser
  /// kept from before
  Future<CardSnapshot> fetchSnapshot(
      {bool forceRefresh = false, bool bypassHttpCache = false}) async {
    final parameters = {
      if (forceRefresh) 'refresh': 'true',
      // A URL never requested before cannot be in any HTTP cache
      if (bypassHttpCache) '_': '${DateTime.now().millisecondsSinceEpoch}',
    };
    // Categories first: a card must not refer to a category added since
    final categories = await _fetchList('categories', parameters);
    final questions = await _fetchList('questions', parameters);
    final snapshot = CardSnapshot(categories, questions);
    // Never replace the saved cards with something that cannot be shown
    if (!snapshot.isPlayable) {
      throw Exception('Le serveur n\'a renvoyé aucune carte.');
    }
    return snapshot;
  }

  Future<List<Map<String, dynamic>>> _fetchList(
      String name, Map<String, String> parameters) async {
    try {
      final uri = Uri.parse('$baseUrl/api/$name');
      final uriWithParams =
          parameters.isEmpty ? uri : uri.replace(queryParameters: parameters);

      final response = await http.get(
        uriWithParams,
        headers: {'Content-Type': 'application/json'},
      ).timeout(_requestTimeout);

      if (response.statusCode == 200) {
        // Explicitly decode as UTF-8 to handle French accents correctly
        final data = json.decode(utf8.decode(response.bodyBytes));
        return List<Map<String, dynamic>>.from(data[name] as List);
      } else if (response.statusCode == 503) {
        throw Exception(
            'Service indisponible. Impossible de récupérer les données.');
      } else {
        throw Exception(
            'Erreur lors de la récupération des données: ${response.statusCode}');
      }
    } on TimeoutException {
      rethrow; // the caller has a dedicated message
    } on SocketException {
      rethrow; // same
    } catch (e) {
      throw Exception('Erreur de connexion au serveur: $e');
    }
  }
}
