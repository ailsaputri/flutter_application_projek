import '../utils/constants.dart';

class MovieDetail {
  final int id;
  final String title;
  final String posterPath;
  final String backdropPath;
  final String overview;
  final double voteAverage;
  final String releaseDate;
  final List<String> genres;
  final int runtime;
  final String director;
  final String writer;
  final String certification;

  MovieDetail({
    required this.id,
    required this.title,
    required this.posterPath,
    required this.backdropPath,
    required this.overview,
    required this.voteAverage,
    required this.releaseDate,
    required this.genres,
    required this.runtime,
    required this.director,
    required this.writer,
    required this.certification,
  });

  factory MovieDetail.fromJson(Map<String, dynamic> json) {
    
    final crew = (json['credits']?['crew'] as List?) ?? [];
    
    final director = crew.firstWhere(
      (member) => member['job'] == 'Director',
      orElse: () => {'name': 'Unknown'},
    )['name'] as String;
    
    final writerJobs = {
      'Screenplay', 'Writer', 'Story', 'Screenstory'
    };
  final writers = crew
    .where((member) => writerJobs.contains(member['job']))
    .map((w) => (w['name'] as String?)?.trim())
    .where((name) => name != null && name.isNotEmpty)
    .map((e) => e!)
    .toSet() 
    .toList();
    final writer = writers.isNotEmpty ? writers.take(3).join(', ') : 'Unknown';

    String certification = '';
    final releaseDates = json['release_dates']?['results'] as List? ?? [];
    
    final priorityCountries = ['ID', 'US', 'GB'];
    for (final countryCode in priorityCountries) {
      final countryRelease = releaseDates.firstWhere(
        (country) => country['iso_3166_1'] == countryCode,
        orElse: () => null,
      );
      
      if (countryRelease != null) {
        final releaseDatesList = countryRelease['release_dates'] as List?;
        if (releaseDatesList != null && releaseDatesList.isNotEmpty) {
          final cert = releaseDatesList[0]['certification'] as String? ?? '';
          if (cert.isNotEmpty) {
            certification = cert;
            break;
          }
        }
      }
    }
    
    if (certification.isEmpty) {
      for (final country in releaseDates) {
        final releaseDatesList = country['release_dates'] as List?;
        if (releaseDatesList != null && releaseDatesList.isNotEmpty) {
          final cert = releaseDatesList[0]['certification'] as String? ?? '';
          if (cert.isNotEmpty) {
            certification = cert;
            break;
          }
        }
      }
    }

    return MovieDetail(
      id: json['id'],
      title: json['title'],
      posterPath: json['poster_path'] ?? '',
      backdropPath: json['backdrop_path'] ?? '',
      overview: json['overview'] ?? '',
      voteAverage: (json['vote_average'] ?? 0.0).toDouble(),
      releaseDate: json['release_date'] ?? '',
    genres: (json['genres'] as List?)
        ?.map((genre) => (genre['name'] as String?) ?? '')
        .where((name) => name.isNotEmpty)
        .toList() ??
      [],
      runtime: json['runtime'] ?? 0,
      director: director,
      writer: writer,
      certification: certification,
    );
  }

  String get fullPosterPath =>
      posterPath.isNotEmpty ? '${Constants.tmdbImageBaseUrl}/w500$posterPath' : '';

  String get fullBackdropPath =>
      backdropPath.isNotEmpty ? '${Constants.tmdbImageBaseUrl}/original$backdropPath' : '';
      
  String get formattedGenres => genres.join(', ');
  
  String get formattedDuration {
    final hours = runtime ~/ 60;
    final minutes = runtime % 60;
    if (hours > 0) {
      return '$hours jam ${minutes > 0 ? '$minutes menit' : ''}';
    }
    return '$minutes menit';
  }
}