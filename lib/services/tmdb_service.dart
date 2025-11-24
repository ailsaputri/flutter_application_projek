import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/movie.dart';
import '../utils/constants.dart';

class TMDBService {
  static const _language = 'id-ID';
  
  Map<String, String> get _headers => {
    'Authorization': 'Bearer ${Constants.tmdbAccessToken}',
    'accept': 'application/json',
  };

  Future<Map<String, dynamic>> getMovieDetails(int movieId) async {
    try {
      final response = await http.get(
        Uri.parse('${Constants.tmdbBaseUrl}/movie/$movieId?language=$_language&append_to_response=credits,release_dates'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        
        final overview = (data['overview'] as String?)?.trim() ?? '';
        if (overview.isEmpty) {
          final enResponse = await http.get(
            Uri.parse('${Constants.tmdbBaseUrl}/movie/$movieId?language=en-US&append_to_response=credits,release_dates'),
            headers: _headers,
          );
          if (enResponse.statusCode == 200) {
            final enData = json.decode(enResponse.body);
            final enOverview = (enData['overview'] as String?)?.trim() ?? '';
            if (enOverview.isNotEmpty) {
              data['overview'] = enOverview; 
            }
          }
        }

        return data;
      } else {
        final error = json.decode(response.body);
        throw Exception(error['status_message'] ?? 'Failed to load movie details');
      }
    } catch (e) {
      throw Exception('Error getting movie details: $e');
    }
  }

  Future<List<Movie>> getNowPlayingMovies({int page = 1}) async {
    try {
      
      final now = DateTime.now();
      final twoMonthsAgo = now.subtract(const Duration(days: 60));
      final dateFilter = '${twoMonthsAgo.year}-${twoMonthsAgo.month.toString().padLeft(2, '0')}-${twoMonthsAgo.day.toString().padLeft(2, '0')}';
      
      final response = await http.get(
        Uri.parse('${Constants.tmdbBaseUrl}/movie/now_playing?language=$_language&primary_release_date.gte=$dateFilter&page=$page'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final movies = (data['results'] as List)
            .map((movie) => Movie.fromJson(movie))
            .toList();
        
        movies.sort((a, b) {
          if (a.releaseDate.isEmpty) return 1;
          if (b.releaseDate.isEmpty) return -1;
          final dateA = DateTime.parse(a.releaseDate);
          final dateB = DateTime.parse(b.releaseDate);
          return dateB.compareTo(dateA); 
        });
        
        return movies;
      } else {
        final error = json.decode(response.body);
        throw Exception(error['status_message'] ?? 'Failed to load now playing movies');
      }
    } catch (e) {
      throw Exception('Error getting now playing movies: $e');
    }
  }
}