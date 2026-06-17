import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  final List<Map<String, String>> _team = const [
    { 'name': 'Lokesh', 'role': 'Full Stack Developer', 'emoji': '👨‍💻', 'bio': 'Led the architecture and React migration of the platform.' },
    { 'name': 'Sarjan', 'role': 'Backend & AI Integration', 'emoji': '🤖', 'bio': 'Built the Flask AI engine and Gemini API integrations.' },
    { 'name': 'Nishanth', 'role': 'UI/UX & Frontend', 'emoji': '🎨', 'bio': 'Designed the user experience and component library.' },
    { 'name': 'Karthick', 'role': 'Data & Market Features', 'emoji': '📊', 'bio': 'Developed market prices, weather, and data pipelines.' },
  ];

  final List<Map<String, String>> _mentors = const [
    { 'name': 'Dr. P. Thangavelu', 'title': 'Principal', 'emoji': '🏛️' },
    { 'name': 'Dr. R. Senthil Kumar', 'title': 'Head of Department', 'emoji': '👨‍🏫' },
  ];

  final List<Map<String, String>> _features = const [
    { 'icon': '🔬', 'title': 'Crop Disease AI', 'desc': 'Upload a leaf photo — Gemini AI identifies diseases and suggests organic + chemical remedies.' },
    { 'icon': '🌤️', 'title': 'Real-time Weather', 'desc': 'Powered by OpenWeatherMap — hourly, daily forecast, air quality, frost risk, and moon phase.' },
    { 'icon': '📈', 'title': 'Market Prices', 'desc': 'Live vegetable prices from government API with AI-estimated fallback via Google Search.' },
    { 'icon': '🌱', 'title': 'AI Crop Planner', 'desc': 'Input crop, area, and location — get a full farming plan with cost and profit estimates.' },
    { 'icon': '🛒', 'title': 'Agro Marketplace', 'desc': 'Direct farm-to-buyer marketplace with Razorpay payments, real-time stock, and order tracking.' },
    { 'icon': '📰', 'title': 'Agri News', 'desc': 'Curated Indian agriculture news via NewsAPI — updated every session.' },
    { 'icon': '🏦', 'title': 'Agri Loan Assistant', 'desc': 'Step-by-step loan eligibility checker with document upload support.' },
    { 'icon': '🤖', 'title': 'AI Chatbot', 'desc': 'Voice + text assistant that understands English and Tamil — powered by Gemini.' },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        title: const Text('ℹ️ About Agro Assistant', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF15803D), Color(0xFF065F46)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Column(
                children: [
                  Text('🌾', style: TextStyle(fontSize: 48)),
                  SizedBox(height: 12),
                  Text(
                    'Agro Assistant',
                    style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 0.8),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Empowering Indian farmers with AI, real-time marketplace, and smart agricultural planning tools.',
                    style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            
            // Platform Mission
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF16A34A).withOpacity(0.2)),
                    ),
                    child: const Column(
                      children: [
                        Text('Our Mission', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        SizedBox(height: 8),
                        Text(
                          'To eliminate middleman exploitation by creating a transparent, technology-driven platform where farmers can sell directly to buyers, get AI crop advice, and access financial tools.',
                          style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                          textAlign: TextAlign.center,
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Features Grid
                  const Text('Platform Features', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: _features.length,
                    itemBuilder: (context, index) {
                      final item = _features[index];
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(item['icon']!, style: const TextStyle(fontSize: 28)),
                            const SizedBox(height: 8),
                            Text(item['title']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13), textAlign: TextAlign.center),
                            const SizedBox(height: 6),
                            Text(item['desc']!, style: const TextStyle(color: Colors.white38, fontSize: 10, height: 1.3), textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 32),

                  // The Team
                  const Text('The Development Team', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _team.length,
                    itemBuilder: (context, index) {
                      final member = _team[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(12)),
                              child: Text(member['emoji']!, style: const TextStyle(fontSize: 22)),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(member['name']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                                  Text(member['role']!, style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 11, fontWeight: FontWeight.w500)),
                                  const SizedBox(height: 4),
                                  Text(member['bio']!, style: const TextStyle(color: Colors.white54, fontSize: 11, height: 1.3)),
                                ],
                              ),
                            )
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 28),

                  // Faculty Mentors
                  const Text('Faculty Mentors', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    children: _mentors.map((m) {
                      return Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white10),
                          ),
                          child: Column(
                            children: [
                              Text(m['emoji']!, style: const TextStyle(fontSize: 24)),
                              const SizedBox(height: 8),
                              Text(m['name']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.center),
                              const SizedBox(height: 2),
                              Text(m['title']!, style: const TextStyle(color: Colors.white38, fontSize: 10), textAlign: TextAlign.center),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
