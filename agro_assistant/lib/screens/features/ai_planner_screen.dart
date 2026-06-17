import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import '../../services/api_service.dart';

class AiPlannerScreen extends StatefulWidget {
  const AiPlannerScreen({super.key});

  @override
  State<AiPlannerScreen> createState() => _AiPlannerScreenState();
}

class _AiPlannerScreenState extends State<AiPlannerScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final TextEditingController _landController = TextEditingController(text: '2.5');
  final TextEditingController _locationController = TextEditingController(text: 'Coimbatore');
  final TextEditingController _soilController = TextEditingController(text: 'Red soil');
  final TextEditingController _budgetController = TextEditingController(text: '50000');

  String _selectedUnit = 'Acres';
  String _selectedSeason = 'Kharif';
  
  bool _isLoading = false;
  Map<String, dynamic>? _plannerResult;
  int? _expandedIndex;

  final List<String> _units = ['Acres', 'Hectares', 'Cents', 'Bigha'];
  final List<String> _seasons = ['Kharif', 'Rabi', 'Summer', 'All Year'];

  Future<void> _generatePlan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _plannerResult = null;
      _expandedIndex = null;
    });

    try {
      final response = await ApiService.post('/planner', {
        'land': _landController.text.trim(),
        'unit': _selectedUnit,
        'season': _selectedSeason,
        'soil': _soilController.text.trim(),
        'location': _locationController.text.trim(),
        'budget': _budgetController.text.trim(),
      });

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        setState(() {
          _plannerResult = decoded;
        });
      } else {
        _showError('AI Planner service error. Status: ${response.statusCode}');
      }
    } catch (e) {
      _showError('Connection failed. Make sure Flask backend is online.');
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
    final cropsList = _plannerResult != null && _plannerResult!['crops'] != null
        ? _plannerResult!['crops'] as List
        : [];
        
    final summary = _plannerResult != null
        ? _plannerResult!['summary'] as String?
        : null;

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
        title: const Text('🌱 AI Crop Planner', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tell us about your Farm',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Enter your agricultural details below. AI will formulate a customized crop planning guide.',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 20),

            // Farm Details Form
            Form(
              key: _formKey,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B).withOpacity(0.4),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white12),
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    // Land Area & Unit
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _landController,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: 'Land Area *',
                              labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
                              filled: true,
                              fillColor: const Color(0xFF0F172A),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                            validator: (val) => (val == null || val.isEmpty) ? 'Required' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedUnit,
                                dropdownColor: const Color(0xFF1E293B),
                                style: const TextStyle(color: Colors.white, fontSize: 13),
                                items: _units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedUnit = val);
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Season & Location
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0F172A),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedSeason,
                                dropdownColor: const Color(0xFF1E293B),
                                style: const TextStyle(color: Colors.white, fontSize: 13),
                                items: _seasons.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedSeason = val);
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _locationController,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              labelText: 'Location / District',
                              labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
                              filled: true,
                              fillColor: const Color(0xFF0F172A),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Soil Type & Budget
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _soilController,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              labelText: 'Soil Type',
                              labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
                              filled: true,
                              fillColor: const Color(0xFF0F172A),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _budgetController,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Budget (₹)',
                              labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
                              filled: true,
                              fillColor: const Color(0xFF0F172A),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Submit Button
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _generatePlan,
                      icon: _isLoading
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
                          : const Icon(LucideIcons.sprout, size: 16),
                      label: const Text('Generate Crop Plan'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.white12,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Plan Summary Output Card
            if (summary != null) ...[
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.green.shade900.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.green.shade500.withOpacity(0.2)),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '📋 PLANNER OVERVIEW',
                      style: TextStyle(color: Colors.green.shade300, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.8),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      summary,
                      style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.45),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Expandable Recommended Crops List
            if (cropsList.isNotEmpty) ...[
              const Text(
                '🌾 Recommended Cultivation Crops',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: cropsList.length,
                itemBuilder: (context, index) {
                  final crop = cropsList[index];
                  final name = crop['name'] ?? 'Crop';
                  final estCost = crop['estimated_cost'] ?? 'N/A';
                  final estProfit = crop['expected_profit'] ?? 'N/A';
                  final isExpanded = _expandedIndex == index;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B).withOpacity(0.3),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isExpanded ? Colors.green.shade500.withOpacity(0.4) : Colors.white12),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFF0F172A),
                            child: Text('🌾', style: TextStyle(fontSize: 18)),
                          ),
                          title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Row(
                              children: [
                                Text('Cost: ₹$estCost', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                                const SizedBox(width: 12),
                                Text('Profit: ₹$estProfit', style: TextStyle(color: Colors.green.shade400, fontSize: 11, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                          trailing: Icon(
                            isExpanded ? LucideIcons.chevron_down : LucideIcons.chevron_right,
                            color: Colors.white38,
                            size: 18,
                          ),
                          onTap: () {
                            setState(() {
                              _expandedIndex = isExpanded ? null : index;
                            });
                          },
                        ),
                        if (isExpanded)
                          Padding(
                            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Divider(color: Colors.white12, height: 1),
                                const SizedBox(height: 12),
                                if (crop['description'] != null)
                                  Text(crop['description'], style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4)),
                                const SizedBox(height: 12),
                                if (crop['tips'] != null) ...[
                                  const Text('🌿 Cultivation Tips', style: TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold, fontSize: 12)),
                                  const SizedBox(height: 4),
                                  Text(crop['tips'], style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4)),
                                  const SizedBox(height: 12),
                                ],
                                _buildDetailRow('💧 Water Irrigation', crop['water_requirement'] ?? 'N/A'),
                                _buildDetailRow('🌱 Fertilizer Dosing', crop['fertilizer'] ?? 'N/A'),
                                _buildDetailRow('⏱️ Crop Cycle Duration', crop['duration'] ?? 'N/A'),
                              ],
                            ),
                          ),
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
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.35)),
          ),
        ],
      ),
    );
  }
}
