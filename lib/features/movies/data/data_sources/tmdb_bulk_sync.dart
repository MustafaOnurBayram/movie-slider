import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../shared/services/supabase_service.dart';

/// One-time bulk import of TMDB popular movies into Supabase.
///
/// Call [TmdbBulkSync.run()] from a debug button or main.dart.
/// Fetches pages 1–25 (~500 movies) and upserts into the movies table.
/// Safe to call multiple times (upsert on id).
class TmdbBulkSync {
  static final _httpClient = http.Client();
  static SupabaseClient get _supabase => SupabaseService.client;

  /// Run the bulk sync. Returns the total number of movies upserted.
  static Future<int> run({int maxPages = 25}) async {
    int totalUpserted = 0;

    for (int page = 1; page <= maxPages; page++) {
      print('>>> BULK SYNC: Fetching TMDB page $page/$maxPages');

      try {
        final uri = Uri.parse(
          '${ApiConstants.tmdbBaseUrl}/movie/popular',
        ).replace(
          queryParameters: {
            'api_key': ApiConstants.tmdbApiKey,
            'page': page.toString(),
            'language': 'en-US',
          },
        );

        final response = await _httpClient
            .get(uri)
            .timeout(const Duration(seconds: 15));

        if (response.statusCode != 200) {
          print('>>> BULK SYNC: TMDB returned ${response.statusCode} for page $page, skipping');
          continue;
        }

        final jsonData = json.decode(response.body) as Map<String, dynamic>;
        final results = jsonData['results'] as List<dynamic>;

        // Map to Supabase rows
        final rows = results.map((movie) {
          final m = movie as Map<String, dynamic>;
          return {
            'id': m['id'] as int,
            'title': m['title'] as String? ?? '',
            'overview': m['overview'] as String? ?? '',
            'genre_ids': (m['genre_ids'] as List<dynamic>?)
                    ?.map((e) => e as int)
                    .toList() ??
                [],
            'vote_average': (m['vote_average'] as num?)?.toDouble() ?? 0.0,
            'popularity': (m['popularity'] as num?)?.toDouble() ?? 0.0,
            'poster_path': m['poster_path'] as String?,
          };
        }).toList();

        // Upsert into Supabase (conflict on id)
        await _supabase.from('movies').upsert(
          rows,
          onConflict: 'id',
        );

        totalUpserted += rows.length;
        print('>>> BULK SYNC: Page $page done — ${rows.length} movies upserted (total: $totalUpserted)');

        // Small delay to avoid rate limiting
        await Future.delayed(const Duration(milliseconds: 250));
      } catch (e) {
        print('>>> BULK SYNC ERROR on page $page: $e');
        continue;
      }
    }

    print('>>> BULK SYNC COMPLETE: $totalUpserted movies total');
    return totalUpserted;
  }
}
