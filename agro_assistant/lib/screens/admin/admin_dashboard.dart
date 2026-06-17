import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  List<DocumentSnapshot> _users = [];
  List<dynamic> _products = [];
  List<DocumentSnapshot> _orders = [];
  
  bool _isLoadingUsers = true;
  bool _isLoadingProducts = true;
  bool _isLoadingOrders = true;

  double _totalGMV = 0.0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchAdminData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchAdminData() async {
    await _fetchUsers();
    await _fetchProducts();
    await _fetchOrders();
  }

  Future<void> _fetchUsers() async {
    setState(() => _isLoadingUsers = true);
    try {
      final qs = await FirebaseFirestore.instance.collection('users').get();
      setState(() {
        _users = qs.docs;
        _isLoadingUsers = false;
      });
    } catch (e) {
      setState(() => _isLoadingUsers = false);
    }
  }

  Future<void> _fetchProducts() async {
    setState(() => _isLoadingProducts = true);
    try {
      final response = await ApiService.get('/get-items');
      if (response.statusCode == 200) {
        setState(() {
          _products = jsonDecode(response.body);
          _isLoadingProducts = false;
        });
      } else {
        setState(() => _isLoadingProducts = false);
      }
    } catch (e) {
      setState(() => _isLoadingProducts = false);
    }
  }

  Future<void> _fetchOrders() async {
    setState(() => _isLoadingOrders = true);
    try {
      final qs = await FirebaseFirestore.instance.collection('orders').orderBy('createdAt', descending: true).get();
      double gmvSum = 0.0;
      for (var doc in qs.docs) {
        gmvSum += double.tryParse(doc.data()['subtotal']?.toString() ?? '0') ?? 0.0;
      }
      setState(() {
        _orders = qs.docs;
        _totalGMV = gmvSum;
        _isLoadingOrders = false;
      });
    } catch (e) {
      setState(() => _isLoadingOrders = false);
    }
  }

  Future<void> _changeUserRole(String userId, String currentRole) async {
    final newRole = currentRole == 'buyer'
        ? 'seller'
        : currentRole == 'seller'
            ? 'delivery'
            : currentRole == 'delivery'
                ? 'admin'
                : 'buyer';

    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'role': newRole,
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('User role updated to: $newRole'), backgroundColor: const Color(0xFF16A34A)),
      );
      _fetchUsers();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Role update failed: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _deleteProduct(String productId) async {
    try {
      await FirebaseFirestore.instance.collection('products').doc(productId).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product deleted by administrator.'), backgroundColor: Colors.redAccent),
      );
      _fetchProducts();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final name = authProvider.userProfile?['displayName'] ?? 'Administrator';
    final email = authProvider.user?.email ?? '';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'A';

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.menu, color: Colors.white),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text('🏛️ CTO Admin Control Panel', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refresh_cw, color: Colors.white70),
            onPressed: _fetchAdminData,
          )
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF4ADE80),
          unselectedLabelColor: Colors.white38,
          indicatorColor: const Color(0xFF16A34A),
          tabs: const [
            Tab(icon: Icon(LucideIcons.users), text: 'Users'),
            Tab(icon: Icon(LucideIcons.shopping_basket), text: 'Crops'),
            Tab(icon: Icon(LucideIcons.clipboard), text: 'Orders'),
          ],
        ),
      ),
      drawer: Drawer(
        backgroundColor: const Color(0xFF0A0A0A),
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF1E1B4B)]),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(initials, style: const TextStyle(fontSize: 22, color: Color(0xFF7C3AED), fontWeight: FontWeight.bold)),
              ),
              accountName: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
              accountEmail: Text(email),
            ),
            ListTile(
              leading: const Icon(LucideIcons.layout_dashboard, color: Colors.white70),
              title: const Text('Admin System Analytics', style: TextStyle(color: Colors.white70)),
              onTap: () => Navigator.pop(context),
            ),
            const Spacer(),
            const Divider(color: Colors.white12),
            ListTile(
              leading: const Icon(LucideIcons.log_out, color: Colors.redAccent),
              title: const Text('Logout', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(context);
                authProvider.logout();
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildUsersTab(),
          _buildProductsTab(),
          _buildOrdersTab(),
        ],
      ),
    );
  }

  Widget _buildUsersTab() {
    return _isLoadingUsers
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF16A34A)))
        : Column(
            children: [
              _buildStatsBanner(),
              Expanded(
                child: _users.isEmpty
                    ? const Center(child: Text('No users registered in Firestore.', style: TextStyle(color: Colors.white38)))
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        itemCount: _users.length,
                        itemBuilder: (context, index) {
                          final doc = _users[index];
                          final data = doc.data() as Map<String, dynamic>?;
                          final uid = doc.id;
                          final uName = data?['displayName'] ?? 'User';
                          final uEmail = data?['email'] ?? '';
                          final uRole = data?['role'] ?? 'buyer';

                          return Card(
                            color: const Color(0xFF0F172A),
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Colors.white10)),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              title: Text(uName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(uEmail, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(color: const Color(0xFF7C3AED).withOpacity(0.2), borderRadius: BorderRadius.circular(4)),
                                    child: Text(
                                      'Role: ${uRole.toUpperCase()}',
                                      style: const TextStyle(color: Color(0xFFA78BFA), fontSize: 9, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              trailing: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E293B), foregroundColor: Colors.white, elevation: 0),
                                icon: const Icon(LucideIcons.user_cog, size: 14),
                                label: const Text('Toggle Role', style: TextStyle(fontSize: 11)),
                                onPressed: () {
                                  _changeUserRole(uid, uRole);
                                },
                              ),
                            ),
                          );
                        },
                      ),
              )
            ],
          );
  }

  Widget _buildProductsTab() {
    return _isLoadingProducts
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF16A34A)))
        : _products.isEmpty
            ? const Center(child: Text('No listed marketplace products found.', style: TextStyle(color: Colors.white38)))
            : ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: _products.length,
                itemBuilder: (context, index) {
                  final product = _products[index];
                  final id = product['id'] ?? '';
                  final name = product['name'] ?? 'Produce';
                  final price = product['price']?.toString() ?? '0';
                  final unit = product['unit'] ?? 'Kg';
                  final seller = product['sellerName'] ?? 'Farmer';
                  final imageUrl = product['imageUrl'];

                  return Card(
                    color: const Color(0xFF0F172A),
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Colors.white10)),
                    child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: imageUrl != null && imageUrl.toString().startsWith('http')
                            ? Image.network(imageUrl, width: 50, height: 50, fit: BoxFit.cover)
                            : Container(width: 50, height: 50, color: Colors.white10, child: const Icon(LucideIcons.image, color: Colors.white24)),
                      ),
                      title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: Text('₹$price / $unit | Seller: $seller', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      trailing: IconButton(
                        icon: const Icon(LucideIcons.trash, color: Colors.redAccent, size: 18),
                        onPressed: () {
                          _showDeleteConfirmDialog(id, name);
                        },
                      ),
                    ),
                  );
                },
              );
  }

  Widget _buildOrdersTab() {
    return _isLoadingOrders
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF16A34A)))
        : _orders.isEmpty
            ? const Center(child: Text('No orders registered on platform.', style: TextStyle(color: Colors.white38)))
            : ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: _orders.length,
                itemBuilder: (context, index) {
                  final doc = _orders[index];
                  final data = doc.data() as Map<String, dynamic>?;
                  final id = doc.id;
                  final buyer = data?['buyerName'] ?? 'Buyer';
                  final subtotal = data?['subtotal']?.toString() ?? '0';
                  final status = data?['status'] ?? 'placed';

                  return Card(
                    color: const Color(0xFF0F172A),
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Colors.white10)),
                    child: ListTile(
                      title: Text('Order #$id', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      subtitle: Text('Buyer: $buyer | GMV Sales: ₹$subtotal', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: status == 'delivered' ? Colors.green.withOpacity(0.2) : Colors.amber.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            color: status == 'delivered' ? Colors.green : Colors.amber,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
  }

  Widget _buildStatsBanner() {
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('Platform GMV', '₹${_totalGMV.toStringAsFixed(0)}'),
          Container(width: 1, height: 40, color: Colors.white10),
          _buildStatItem('Users Active', '${_users.length}'),
          Container(width: 1, height: 40, color: Colors.white10),
          _buildStatItem('Listed Crops', '${_products.length}'),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String val) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
        const SizedBox(height: 4),
        Text(val, style: const TextStyle(color: Color(0xFF7C3AED), fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }

  void _showDeleteConfirmDialog(String id, String name) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          title: const Text('Delete crop product?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to remove "$name" from the marketplace as administrator?', style: const TextStyle(color: Colors.white70)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _deleteProduct(id);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
              child: const Text('Delete Crop'),
            )
          ],
        );
      },
    );
  }
}
