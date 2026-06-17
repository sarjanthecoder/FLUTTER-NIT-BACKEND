import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import '../../services/api_service.dart';
import '../../providers/auth_provider.dart';
import '../features/weather_screen.dart';
import '../features/crop_disease_screen.dart';
import '../features/agro_bot_screen.dart';
import '../features/market_prices_screen.dart';
import '../features/ai_planner_screen.dart';
import '../features/agri_news_screen.dart';
import '../features/agro_loan_screen.dart';
import '../features/marketplace_screen.dart';
import '../features/community_screen.dart';
import 'profile_screen.dart';
import 'my_orders_screen.dart';
import 'support_screen.dart';

class BuyerDashboard extends StatefulWidget {
  const BuyerDashboard({super.key});

  @override
  State<BuyerDashboard> createState() => _BuyerDashboardState();
}

class _BuyerDashboardState extends State<BuyerDashboard> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadSavedIp();
  }

  void _showNotificationsPanel(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(LucideIcons.bell, color: Color(0xFF4ADE80)),
                      SizedBox(width: 8),
                      Text(
                        'Notifications',
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () async {
                      final batch = FirebaseFirestore.instance.batch();
                      final unreadSnaps = await FirebaseFirestore.instance
                          .collection('notifications')
                          .where('userId', isEqualTo: uid)
                          .where('isRead', isEqualTo: false)
                          .get();
                      for (var doc in unreadSnaps.docs) {
                        batch.update(doc.reference, {'isRead': true});
                      }
                      await batch.commit();
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Mark all read', style: TextStyle(color: Color(0xFF4ADE80), fontSize: 13)),
                  )
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: Colors.white10),
              const SizedBox(height: 12),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('notifications')
                      .where('userId', isEqualTo: uid)
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.redAccent)));
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: Color(0xFF16A34A)));
                    }
                    final docs = snapshot.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(LucideIcons.bell_off, size: 48, color: Colors.white24),
                            SizedBox(height: 12),
                            Text('No notifications yet', style: TextStyle(color: Colors.white38, fontSize: 13)),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final data = doc.data() as Map<String, dynamic>?;
                        final title = data?['title'] ?? 'Alert';
                        final body = data?['body'] ?? '';
                        final isRead = data?['isRead'] ?? false;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isRead ? Colors.transparent : const Color(0xFF1E293B).withOpacity(0.4),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isRead ? Colors.white10 : const Color(0xFF4ADE80).withOpacity(0.2)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.only(top: 6, right: 12),
                                decoration: BoxDecoration(
                                  color: isRead ? Colors.transparent : const Color(0xFF4ADE80),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      body,
                                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(LucideIcons.trash_2, size: 16, color: Colors.redAccent),
                                onPressed: () {
                                  FirebaseFirestore.instance.collection('notifications').doc(doc.id).delete();
                                },
                              )
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Load the dynamically saved backend IP from SharedPreferences
  Future<void> _loadSavedIp() async {
    final prefs = await SharedPreferences.getInstance();
    final savedIp = prefs.getString('backend_ip');
    if (savedIp != null && savedIp.isNotEmpty) {
      setState(() {
        ApiService.baseUrl = savedIp;
      });
    }
  }

  // Save the new backend IP
  Future<void> _saveIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('backend_ip', ip);
    setState(() {
      ApiService.baseUrl = ip;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backend URL set to: ${ApiService.baseUrl}'),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
    }
  }

  // Dialog to configure the backend server IP address
  void _showSettingsDialog() {
    final controller = TextEditingController(text: ApiService.baseUrl.replaceFirst('http://', '').replaceFirst('https://', ''));
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          title: const Text('Backend IP Configuration', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the IP address of your Flask backend (running on your laptop):',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'e.g. 192.168.1.100:5000',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: const Color(0xFF0F172A),
                  prefixText: 'http://',
                  prefixStyle: const TextStyle(color: Colors.white54),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Make sure both your laptop and phone are connected to the same Wi-Fi network.',
                style: TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () {
                _saveIp(controller.text.trim());
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Save Connect'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final name = authProvider.userProfile?['displayName'] ?? 'User';
    final initials = (name.isNotEmpty) ? name[0].toUpperCase() : 'U';

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFF050505),
      appBar: _currentIndex == 0
          ? AppBar(
              backgroundColor: const Color(0xFF0A0A0A),
              elevation: 0,
              leading: IconButton(
                icon: const Icon(LucideIcons.menu, color: Colors.white),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              ),
              title: Row(
                children: [
                  const Text('🌿 ', style: TextStyle(fontSize: 20)),
                  Text(
                    'Agro Assistant',
                    style: TextStyle(
                      color: Colors.green.shade400,
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
              actions: [
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('notifications')
                      .where('userId', isEqualTo: FirebaseAuth.instance.currentUser?.uid)
                      .where('isRead', isEqualTo: false)
                      .snapshots(),
                  builder: (context, snapshot) {
                    final unreadCount = snapshot.data?.docs.length ?? 0;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(LucideIcons.bell, color: Colors.white70),
                          tooltip: 'Notifications',
                          onPressed: () => _showNotificationsPanel(context),
                        ),
                        if (unreadCount > 0)
                          Positioned(
                            right: 6,
                            top: 6,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: Colors.redAccent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
                              child: Text(
                                '$unreadCount',
                                style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                      ],
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(LucideIcons.radio, color: Colors.white70),
                  tooltip: 'AI Voice assistant',
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Voice Assistant: Say "Weather" or "Crop Scan"')),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(LucideIcons.settings_2, color: Colors.white70),
                  tooltip: 'Backend IP configuration',
                  onPressed: _showSettingsDialog,
                ),
                const SizedBox(width: 8),
              ],
            )
          : null,
      drawer: Drawer(
        backgroundColor: const Color(0xFF0A0A0A),
        child: SafeArea(
          child: Column(
            children: [
              // Drawer Custom Header matching UI layout from phone screenshot
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Stack(
                          children: [
                            CircleAvatar(
                              radius: 36,
                              backgroundColor: const Color(0xFF16A34A),
                              child: Text(
                                initials,
                                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                            Positioned(
                              right: 2,
                              bottom: 2,
                              child: Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF00FF00),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFF0A0A0A), width: 2),
                                ),
                              ),
                            )
                          ],
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF16A34A).withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFF16A34A).withOpacity(0.3)),
                              ),
                              child: const Text(
                                'BUYER',
                                style: TextStyle(color: Color(0xFF00FF00), fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                    const SizedBox(height: 20),
                    
                    // Drawer Weather Widget Card
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF151515),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.wb_sunny, color: Colors.orange, size: 28),
                          SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '31°C',
                                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Tamil Nadu',
                                style: TextStyle(color: Colors.white54, fontSize: 11),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Drawer Navigation Menu Items
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildDrawerItem(
                      emoji: '🏠',
                      title: 'Dashboard',
                      isSelected: _currentIndex == 0,
                      onTap: () {
                        setState(() => _currentIndex = 0);
                        Navigator.pop(context);
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '🛒',
                      title: 'Shop',
                      isSelected: false,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const MarketplaceScreen()));
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '🛍️',
                      title: 'My Cart',
                      isSelected: false,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const MarketplaceScreen(showCartInitially: true)));
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '📋',
                      title: 'My Orders',
                      isSelected: false,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const MyOrdersScreen()));
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '👤',
                      title: 'Profile',
                      isSelected: false,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '🔬',
                      title: 'Crop Guide',
                      isSelected: _currentIndex == 1,
                      onTap: () {
                        setState(() => _currentIndex = 1);
                        Navigator.pop(context);
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '🌤️',
                      title: 'Weather',
                      isSelected: _currentIndex == 2,
                      onTap: () {
                        setState(() => _currentIndex = 2);
                        Navigator.pop(context);
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '📈',
                      title: 'Market Prices',
                      isSelected: _currentIndex == 3,
                      onTap: () {
                        setState(() => _currentIndex = 3);
                        Navigator.pop(context);
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '🌱',
                      title: 'AI Planner',
                      isSelected: _currentIndex == 4,
                      onTap: () {
                        setState(() => _currentIndex = 4);
                        Navigator.pop(context);
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '📰',
                      title: 'Agri News',
                      isSelected: false,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AgriNewsScreen()));
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '🤖',
                      title: 'AI Chat',
                      isSelected: false,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AgroBotScreen()));
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '🏦',
                      title: 'Agri Loan',
                      isSelected: false,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AgroLoanScreen()));
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '🌎',
                      title: 'Community',
                      isSelected: false,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const CommunityScreen()));
                      },
                    ),
                    _buildDrawerItem(
                      emoji: '📞',
                      title: 'Customer Support',
                      isSelected: false,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen()));
                      },
                    ),
                  ],
                ),
              ),
              
              // Logout item at the bottom of the Drawer
              const Divider(color: Colors.white12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: _buildDrawerItem(
                  emoji: '🚪',
                  title: 'Logout',
                  isSelected: false,
                  isLogout: true,
                  onTap: () {
                    Navigator.pop(context);
                    authProvider.logout();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: const Color(0xFFEFF5ED),
          indicatorColor: const Color(0xFFD2E8D2),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11);
            }
            return const TextStyle(color: Colors.black54, fontSize: 11);
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: Colors.black, size: 24);
            }
            return const IconThemeData(color: Colors.black54, size: 24);
          }),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.grid_view), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.eco_outlined), label: 'Crop'),
            NavigationDestination(icon: Icon(Icons.cloud_outlined), label: 'Weather'),
            NavigationDestination(icon: Icon(Icons.local_offer_outlined), label: 'Prices'),
            NavigationDestination(icon: Icon(Icons.psychology_outlined), label: 'Planner'),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return _buildHomeTab(context);
      case 1:
        return const CropDiseaseScreen();
      case 2:
        return const WeatherScreen();
      case 3:
        return const MarketPricesScreen();
      case 4:
        return const AiPlannerScreen();
      default:
        return _buildHomeTab(context);
    }
  }

  // Active item has bright neon green pill background: green container with rounded corners, green icon, bold black text, and right dot indicator
  Widget _buildDrawerItem({
    required String emoji,
    required String title,
    required VoidCallback onTap,
    required bool isSelected,
    bool isLogout = false,
  }) {
    if (isLogout) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
            child: const Text('🚪', style: TextStyle(fontSize: 16)),
          ),
          title: const Text('Logout', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 14)),
          onTap: onTap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF00FF00) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: Text(
          emoji,
          style: const TextStyle(fontSize: 18),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 14,
          ),
        ),
        trailing: isSelected
            ? Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: Colors.black, shape: BoxShape.circle),
              )
            : null,
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildHomeTab(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final profile = authProvider.userProfile;
    final name = profile?['displayName'] ?? 'User';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Header
          Text(
            'Welcome, $name!',
            style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'What would you like to check today?',
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
          const SizedBox(height: 28),

          // Feature Panels Section
          _buildFeaturePanel(
            context,
            icon: '🔬',
            title: 'CROP DISEASE GUIDE',
            description: 'Upload leaf photo to diagnose diseases and get organic treatments.',
            color: const Color(0xFF4ADE80),
            bgAsset: 'https://images.unsplash.com/photo-1500382017468-9049fed747ef?w=600&q=80',
            onTap: () => setState(() => _currentIndex = 1),
          ),
          const SizedBox(height: 16),
          _buildFeaturePanel(
            context,
            icon: '🌤️',
            title: 'WEATHER INTELLIGENCE',
            description: '7-day forecast with AI farming advisories and warnings.',
            color: const Color(0xFF60A5FA),
            bgAsset: 'https://images.unsplash.com/photo-1504608524841-42584120d693?w=600&q=80',
            onTap: () => setState(() => _currentIndex = 2),
          ),
          const SizedBox(height: 16),
          _buildFeaturePanel(
            context,
            icon: '🌱',
            title: 'AI STRATEGIC PLANNER',
            description: 'Intelligent crop recommendations based on land, season, and budget.',
            color: const Color(0xFFC084FC),
            bgAsset: 'https://images.unsplash.com/photo-1416879595882-3373a0480b5b?w=600&q=80',
            onTap: () => setState(() => _currentIndex = 4),
          ),
          const SizedBox(height: 16),
          _buildFeaturePanel(
            context,
            icon: '📈',
            title: 'MARKET PRICES',
            description: 'Live vegetable and commodity prices from local APMC markets.',
            color: const Color(0xFFFBBF24),
            bgAsset: 'https://images.unsplash.com/photo-1611974789855-9c2a0a7236a3?w=600&q=80',
            onTap: () => setState(() => _currentIndex = 3),
          ),
          const SizedBox(height: 16),
          _buildFeaturePanel(
            context,
            icon: '🛒',
            title: 'BUY / SELL MARKETPLACE',
            description: 'Buy and sell fresh farm produce directly from local farmers.',
            color: const Color(0xFF39FF14),
            bgAsset: 'https://images.unsplash.com/photo-1488459716781-31db52582fe9?w=600&q=80',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MarketplaceScreen())),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturePanel(
    BuildContext context, {
    required String icon,
    required String title,
    required String description,
    required Color color,
    required String bgAsset,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 145,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.25), width: 1),
          image: DecorationImage(
            image: NetworkImage(bgAsset),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.78), BlendMode.darken),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: color.withOpacity(0.5)),
                  ),
                  child: Text(icon, style: const TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              description,
              style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
