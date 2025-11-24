import 'package:flutter/material.dart';
import '../models/movie.dart';
import '../services/tmdb_service.dart';
import 'movie_detail_screen.dart';

class AllMoviesScreen extends StatefulWidget {
  const AllMoviesScreen({Key? key}) : super(key: key);

  @override
  State<AllMoviesScreen> createState() => _AllMoviesScreenState();
}

class _AllMoviesScreenState extends State<AllMoviesScreen> {
  final TMDBService _tmdbService = TMDBService();
  List<Movie> _movies = [];
  List<Movie> _filteredMovies = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadMovies();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterMovies() {
    if (!mounted) return; 
    
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredMovies = _movies;
      } else {
        _filteredMovies = _movies
            .where((movie) => movie.title.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  Future<void> _loadMovies() async {
    try {
      final movies = await _tmdbService.getNowPlayingMovies();
      
      if (!mounted) return; 
      
      setState(() {
        _movies = movies;
        _filteredMovies = movies;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return; 
      
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF171625),
      appBar: AppBar(
        backgroundColor: const Color(0xFF171625),
        title: const Text(
          'Sedang Tayang',
          style: TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildSearchBar(),
                Expanded(
                  child: _filteredMovies.isEmpty
                      ? Center(
                          child: Text(
                            'Film tidak ditemukan',
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        )
                      : LayoutBuilder(
                          builder: (context, constraints) {
                            // Hitung rasio dinamis berdasarkan lebar item agar tinggi cukup untuk poster + teks.
                            const columns = 2;
                            const horizontalPadding = 16.0; // padding GridView
                            const crossAxisSpacing = 16.0;
                            final availableWidth = constraints.maxWidth - horizontalPadding * 2;
                            final itemWidth = (availableWidth - crossAxisSpacing) / columns;

                            // Komponen tinggi tambahan di bawah poster:
                            const spacingBelowPoster = 8.0;
                            const titleReservedHeight = 54.0; // untuk hingga 3 baris
                            const spacingBeforeRating = 4.0;
                            const ratingRowHeightApprox = 20.0; // ikon kecil + teks
                            const posterHeightMultiplier = 1.5; // karena aspectRatio width/height = 2/3 => height = 3/2 width = 1.5 * width

                            final posterHeight = itemWidth * posterHeightMultiplier;
                            final totalHeight = posterHeight + spacingBelowPoster + titleReservedHeight + spacingBeforeRating + ratingRowHeightApprox;
                            final dynamicRatio = itemWidth / totalHeight; // width / height

                            return GridView.builder(
                              padding: const EdgeInsets.all(16),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                childAspectRatio: dynamicRatio,
                                crossAxisSpacing: crossAxisSpacing,
                                mainAxisSpacing: 16,
                              ),
                              itemCount: _filteredMovies.length,
                              itemBuilder: (context, index) {
                                final movie = _filteredMovies[index];
                                return _buildMovieCard(movie);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.2),
        borderRadius: BorderRadius.circular(30),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => _filterMovies(),
        decoration: InputDecoration(
          hintText: 'Search',
          hintStyle: TextStyle(color: Colors.grey[400]),
          prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  icon: Icon(Icons.close, color: Colors.grey[400]),
                  onPressed: () {
                    _searchController.clear();
                    _filterMovies();
                  },
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
        style: const TextStyle(color: Colors.white),
      ),
    );
  }

  Widget _buildMovieCard(Movie movie) {
    // Kartu seragam: poster dengan AspectRatio tetap, area judul & rating memiliki tinggi pasti.
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailScreen(movieId: movie.id),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Poster dengan rasio konsisten (2:3) agar semua tinggi sama relatif terhadap lebar.
            AspectRatio(
              aspectRatio: 2 / 3,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  image: DecorationImage(
                    image: NetworkImage(movie.fullPosterPath),
                    fit: BoxFit.cover,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Reservasi tinggi tetap untuk judul agar tidak mengubah tinggi total kartu.
            SizedBox(
              height: 54, // Tinggi untuk maksimal 3 baris judul.
              child: Align(
                alignment: Alignment.topLeft,
                child: Text(
                  movie.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.star, color: Colors.amber, size: 16),
                const SizedBox(width: 4),
                Text(
                  movie.voteAverage.toStringAsFixed(1),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}