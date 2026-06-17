import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import '../../services/api_service.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _currentCity = "Coimbatore";
  bool _isLoading = false;
  Map<String, dynamic>? _weatherData;
  Map<String, dynamic>? _aiAdviceData;
  bool _aiLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchWeatherData(_currentCity);
  }

  // Fetch weather from Flask backend
  Future<void> _fetchWeatherData(String city) async {
    setState(() {
      _isLoading = true;
      _weatherData = null;
      _aiAdviceData = null;
    });

    try {
      final response = await ApiService.get('/weather?city=${Uri.encodeComponent(city)}');
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        setState(() {
          _weatherData = decoded;
        });
        
        // Parallel call to fetch AI weather intelligence
        _fetchWeatherIntelligence(decoded, city);
      } else {
        _showError('City not found. Please try again.');
      }
    } catch (e) {
      _showError('Could not load weather. Check backend connection.');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Fetch AI advice from the backend
  Future<void> _fetchWeatherIntelligence(Map<String, dynamic> weather, String city) async {
    setState(() {
      _aiLoading = true;
    });
    try {
      final response = await ApiService.post('/weather-intelligence', {
        'weather': weather,
        'city': city,
      });
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        setState(() {
          _aiAdviceData = decoded;
        });
      }
    } catch (e) {
      debugPrint('AI Weather Intel Error: $e');
    } finally {
      setState(() {
        _aiLoading = false;
      });
    }
  }

  void _showError(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
      );
    }
  }

  String _getWeatherEmoji(int? id) {
    if (id == null) return '🌤️';
    if (id < 300) return '⛈️'; // Thunder
    if (id < 400) return '🌦️'; // Drizzle
    if (id < 600) return '🌧️'; // Rain
    if (id < 700) return '❄️'; // Snow
    if (id < 800) return '🌫️'; // Mist
    if (id == 800) return '☀️'; // Clear
    if (id <= 803) return '⛅'; // Few clouds
    return '☁️'; // Overcast
  }

  LinearGradient _getBackgroundGradient(int? id) {
    if (id == null) return const LinearGradient(colors: [Color(0xFF0F172A), Color(0xFF1E293B)]);
    if (id < 600) return const LinearGradient(colors: [Color(0xFF1E293B), Color(0xFF334155)], begin: Alignment.topCenter, end: Alignment.bottomCenter); // Rain
    if (id == 800) return const LinearGradient(colors: [Color(0xFF0284C7), Color(0xFF0EA5E9), Color(0xFF38BDF8)], begin: Alignment.topCenter, end: Alignment.bottomCenter); // Sunny Clear Blue
    return const LinearGradient(colors: [Color(0xFF334155), Color(0xFF475569)], begin: Alignment.topCenter, end: Alignment.bottomCenter); // Cloudy
  }

  @override
  Widget build(BuildContext context) {
    final weatherId = _weatherData != null && _weatherData!['current'] != null && _weatherData!['current']['weather'] != null && _weatherData!['current']['weather'].isNotEmpty
        ? _weatherData!['current']['weather'][0]['id'] as int?
        : null;

    final conditionText = _weatherData != null && _weatherData!['current'] != null && _weatherData!['current']['weather'] != null && _weatherData!['current']['weather'].isNotEmpty
        ? _weatherData!['current']['weather'][0]['description'] as String
        : 'Clear sky';

    final temp = _weatherData != null && _weatherData!['current'] != null
        ? (_weatherData!['current']['temp'] as num).round()
        : null;

    final feelsLike = _weatherData != null && _weatherData!['current'] != null
        ? (_weatherData!['current']['feels_like'] as num).round()
        : null;

    final humidity = _weatherData != null && _weatherData!['current'] != null
        ? _weatherData!['current']['humidity']
        : null;

    final wind = _weatherData != null && _weatherData!['current'] != null
        ? _weatherData!['current']['wind_speed']
        : null;

    final pressure = _weatherData != null && _weatherData!['current'] != null
        ? _weatherData!['current']['pressure']
        : null;

    final visibility = _weatherData != null && _weatherData!['current'] != null
        ? ((_weatherData!['current']['visibility'] ?? 10000) / 1000).toStringAsFixed(1)
        : null;

    final forecastList = _weatherData != null && _weatherData!['daily'] != null
        ? _weatherData!['daily'] as List
        : null;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: _getBackgroundGradient(weatherId)),
        child: SafeArea(
          child: Column(
            children: [
              // Search Header
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        (ModalRoute.of(context)?.canPop ?? false)
                            ? LucideIcons.arrow_left
                            : LucideIcons.menu,
                        color: Colors.white,
                      ),
                      onPressed: () {
                        if (ModalRoute.of(context)?.canPop ?? false) {
                          Navigator.pop(context);
                        } else {
                          Scaffold.of(context).openDrawer();
                        }
                      },
                    ),
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(0.15)),
                        ),
                        child: TextField(
                          controller: _searchController,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Search city...',
                            hintStyle: TextStyle(color: Colors.white54, fontSize: 14),
                            prefixIcon: Icon(LucideIcons.search, color: Colors.white54, size: 18),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 12),
                          ),
                          onSubmitted: (val) {
                            if (val.trim().isNotEmpty) {
                              _currentCity = val.trim();
                              _fetchWeatherData(_currentCity);
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Main Body
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: Colors.white))
                    : SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: _weatherData == null
                            ? const Padding(
                                padding: EdgeInsets.symmetric(vertical: 60),
                                child: Text('No weather data. Search for a city.', style: TextStyle(color: Colors.white70)),
                              )
                            : Column(
                                children: [
                                  // Current Weather Info
                                  const SizedBox(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(LucideIcons.map_pin, color: Colors.white70, size: 16),
                                      const SizedBox(width: 6),
                                      Text(
                                        _weatherData!['city_name'] ?? _currentCity,
                                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _getWeatherEmoji(weatherId),
                                    style: const TextStyle(fontSize: 90),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    '$temp°C',
                                    style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.w900),
                                  ),
                                  Text(
                                    conditionText.toUpperCase(),
                                    style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 1.0),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Feels like $feelsLike°C  •  Wind $wind m/s',
                                    style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                                  ),
                                  const SizedBox(height: 32),

                                  // Weather Constants Cards
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black26,
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(color: Colors.white.withOpacity(0.08)),
                                    ),
                                    padding: const EdgeInsets.all(20),
                                    child: GridView.count(
                                      crossAxisCount: 2,
                                      childAspectRatio: 2.2,
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      mainAxisSpacing: 12,
                                      crossAxisSpacing: 16,
                                      children: [
                                        _buildConstantChip(LucideIcons.droplets, 'Humidity', '$humidity%'),
                                        _buildConstantChip(LucideIcons.wind, 'Wind Speed', '$wind m/s'),
                                        _buildConstantChip(LucideIcons.gauge, 'Pressure', '$pressure hPa'),
                                        _buildConstantChip(LucideIcons.eye, 'Visibility', '$visibility km'),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // AI Farming Advice Card
                                  Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade900.withOpacity(0.35),
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(color: Colors.green.shade400.withOpacity(0.2)),
                                    ),
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const Text('🤖', style: TextStyle(fontSize: 20)),
                                            const SizedBox(width: 8),
                                            Text(
                                              'AI FARMING ADVICE',
                                              style: TextStyle(color: Colors.green.shade300, fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 1.0),
                                            ),
                                            const Spacer(),
                                            if (_aiLoading)
                                              const SizedBox(
                                                width: 14,
                                                height: 14,
                                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        _aiAdviceData != null
                                            ? Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    _aiAdviceData!['summary'] ?? '',
                                                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                                                  ),
                                                  const SizedBox(height: 10),
                                                  _buildAdviceRow('🚜 Agri Impact', _aiAdviceData!['agri_impact'] ?? ''),
                                                  _buildAdviceRow('🧥 What to Wear', _aiAdviceData!['what_to_wear'] ?? ''),
                                                  _buildAdviceRow('💡 Trivia Fact', _aiAdviceData!['fun_fact'] ?? ''),
                                                ],
                                              )
                                            : Text(
                                                '🌡️ Moderate temperatures at $temp°C. Good condition for sowing and pesticide spraying. Keep crops well irrigated.',
                                                style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                                              ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 24),

                                  // Forecast List
                                  if (forecastList != null) ...[
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        '7-DAY FORECAST',
                                        style: TextStyle(color: Colors.white.withOpacity(0.5), fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.0),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    ListView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: forecastList.length,
                                      itemBuilder: (context, index) {
                                        final day = forecastList[index];
                                        final dt = day['dt'] as int;
                                        final dateStr = DateTime.fromMillisecondsSinceEpoch(dt * 1000).toLocal();
                                        final dayName = index == 0 ? 'Today' : _getDayName(dateStr.weekday);
                                        
                                        final dayTemp = day['temp'] != null && day['temp']['day'] != null
                                            ? (day['temp']['day'] as num).round()
                                            : temp ?? 30;
                                        final dayCondId = day['weather'] != null && day['weather'].isNotEmpty
                                            ? day['weather'][0]['id'] as int
                                            : 800;
                                        final dayCondDesc = day['weather'] != null && day['weather'].isNotEmpty
                                            ? day['weather'][0]['main'] as String
                                            : 'Clear';

                                        return Container(
                                          margin: const EdgeInsets.only(bottom: 8),
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(0.06),
                                            borderRadius: BorderRadius.circular(16),
                                          ),
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                flex: 3,
                                                child: Text(dayName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                              ),
                                              Expanded(
                                                flex: 2,
                                                child: Row(
                                                  children: [
                                                    Text(_getWeatherEmoji(dayCondId), style: const TextStyle(fontSize: 18)),
                                                    const SizedBox(width: 8),
                                                    Text(dayCondDesc, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                                  ],
                                                ),
                                              ),
                                              Text('$dayTemp°C', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                  const SizedBox(height: 40),
                                ],
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConstantChip(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Colors.white54, size: 20),
        const SizedBox(width: 8),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10)),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    );
  }

  Widget _buildAdviceRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.35)),
        ],
      ),
    );
  }

  String _getDayName(int day) {
    switch (day) {
      case 1: return 'Monday';
      case 2: return 'Tuesday';
      case 3: return 'Wednesday';
      case 4: return 'Thursday';
      case 5: return 'Friday';
      case 6: return 'Saturday';
      case 7: return 'Sunday';
      default: return '';
    }
  }
}
