import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import '../../services/api_service.dart';

class MarketPricesScreen extends StatefulWidget {
  const MarketPricesScreen({super.key});

  @override
  State<MarketPricesScreen> createState() => _MarketPricesScreenState();
}

class _MarketPricesScreenState extends State<MarketPricesScreen> {
  final TextEditingController _vegController = TextEditingController(text: 'Tomato');
  final TextEditingController _locationController = TextEditingController(text: 'Coimbatore');
  bool _isLoading = false;
  
  Map<String, dynamic>? _priceData;
  Map<String, dynamic>? _vegInfo;

  @override
  void initState() {
    super.initState();
    _fetchPriceInfo();
  }

  Future<void> _fetchPriceInfo() async {
    final veg = _vegController.text.trim();
    final location = _locationController.text.trim();
    if (veg.isEmpty || location.isEmpty) {
      _showError('Please fill in both fields.');
      return;
    }

    setState(() {
      _isLoading = true;
      _priceData = null;
      _vegInfo = null;
    });

    try {
      // 1. Fetch Prices
      final priceRes = await ApiService.get('/prices?vegetable=${Uri.encodeComponent(veg)}&location=${Uri.encodeComponent(location)}');
      if (priceRes.statusCode == 200) {
        final priceDecoded = jsonDecode(priceRes.body);
        if (priceDecoded['prices'] != null && priceDecoded['prices'].isNotEmpty) {
          setState(() {
            _priceData = priceDecoded['prices'][0];
          });
        } else {
          _showError('No price records found for this location.');
        }
      }

      // 2. Fetch Vegetable Info in parallel
      final infoRes = await ApiService.get('/vegetable-info?name=${Uri.encodeComponent(veg)}');
      if (infoRes.statusCode == 200) {
        setState(() {
          _vegInfo = jsonDecode(infoRes.body);
        });
      }
    } catch (e) {
      _showError('Failed to fetch data. Make sure backend is running.');
    } finally {
      setState(() {
        _isLoading = false;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        leading: (ModalRoute.of(context)?.canPop ?? false)
            ? IconButton(
                icon: const Icon(LucideIcons.arrow_left, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              )
            : IconButton(
                icon: const Icon(LucideIcons.menu, color: Colors.white),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
        title: const Text('📈 Live Market Prices', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Mandi Price Checker',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tracks live vegetable and fruit prices from APMC markets across India.',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 20),

            // Mandi Search Form
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withOpacity(0.4),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _vegController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Vegetable Name',
                      labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
                      filled: true,
                      fillColor: const Color(0xFF0F172A),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _locationController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      labelText: 'Market / City Name',
                      labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
                      filled: true,
                      fillColor: const Color(0xFF0F172A),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _fetchPriceInfo,
                    icon: _isLoading
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                        : const Icon(LucideIcons.search, size: 16),
                    label: const Text('Search Mandi Price'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF16A34A),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.white12,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Live Price Result Card
            if (_priceData != null) ...[
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.green.shade500.withOpacity(0.2)),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_priceData!['name']} in ${_priceData!['location']}'.toUpperCase(),
                      style: const TextStyle(color: Colors.white54, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _priceData!['price'] ?? 'Price unavailable',
                      style: TextStyle(color: Colors.green.shade400, fontSize: 28, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Price source: APMC Live Database / AI Search Fallback',
                      style: TextStyle(color: Colors.white30, fontSize: 10),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Vegetable Info Panel (Nutrition / Cultivation / History)
            if (_vegInfo != null) ...[
              const Text(
                '🌿 Cultivation & Botanical Guide',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              // Image Header Card
              if (_vegInfo!['image_url'] != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.network(
                    _vegInfo!['image_url'],
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  ),
                ),
              const SizedBox(height: 16),

              // Description/History Card
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B).withOpacity(0.3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Origin & History', style: TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    Text(
                      _vegInfo!['history'] ?? 'Historical details unavailable.',
                      style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Cultivation Guide Card
              if (_vegInfo!['cultivation'] != null)
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B).withOpacity(0.3),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white12),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Cultivation Requirements', style: TextStyle(color: Color(0xFFC084FC), fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 12),
                      _buildInfoRow('🌱 Soil type', _vegInfo!['cultivation']['soil'] ?? 'N/A'),
                      _buildInfoRow('💧 Irrigation', _vegInfo!['cultivation']['water'] ?? 'N/A'),
                      _buildInfoRow('🌤️ Climate', _vegInfo!['cultivation']['climate'] ?? 'N/A'),
                    ],
                  ),
                ),
              const SizedBox(height: 16),

              // Nutrition Card
              if (_vegInfo!['nutrition'] != null)
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B).withOpacity(0.3),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white12),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Nutritional Content (per 100g)', style: TextStyle(color: Color(0xFFFBBF24), fontWeight: FontWeight.bold, fontSize: 13)),
                      const SizedBox(height: 12),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: (_vegInfo!['nutrition'] as List).length,
                        itemBuilder: (context, index) {
                          final item = _vegInfo!['nutrition'][index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(item['nutrient'] ?? '', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                Text(item['value'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 40),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.35)),
          ),
        ],
      ),
    );
  }
}
