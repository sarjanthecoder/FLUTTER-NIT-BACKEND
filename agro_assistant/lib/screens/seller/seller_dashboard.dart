import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../features/add_product_screen.dart';

class SellerDashboard extends StatefulWidget {
  const SellerDashboard({super.key});

  @override
  State<SellerDashboard> createState() => _SellerDashboardState();
}

class _SellerDashboardState extends State<SellerDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
  List<dynamic> _myProducts = [];
  List<DocumentSnapshot> _sellerOrders = [];
  bool _isLoadingProducts = true;
  bool _isLoadingOrders = true;

  double _totalRevenue = 0.0;
  int _pendingOrdersCount = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchSellerData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchSellerData() async {
    await _fetchMyProducts();
    await _fetchSellerOrders();
  }

  Future<void> _fetchMyProducts() async {
    setState(() => _isLoadingProducts = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      final response = await ApiService.get('/get-items');
      if (response.statusCode == 200) {
        final List<dynamic> allProducts = jsonDecode(response.body);
        setState(() {
          _myProducts = allProducts.where((p) => p['sellerId'] == user?.uid).toList();
          _isLoadingProducts = false;
        });
      } else {
        setState(() => _isLoadingProducts = false);
      }
    } catch (e) {
      setState(() => _isLoadingProducts = false);
    }
  }

  Future<void> _fetchSellerOrders() async {
    setState(() => _isLoadingOrders = true);
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .get();

      double revenueSum = 0.0;
      int pendingSum = 0;
      List<DocumentSnapshot> matchingOrders = [];

      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final items = data['items'] as List<dynamic>? ?? [];
        
        // Check if this order contains any item belonging to this seller
        bool hasSellerItem = false;
        double sellerSubtotal = 0.0;
        
        for (var item in items) {
          // Look up seller ID from the product database if not in item payload
          // In standard setup, the product ID matches the keys
          final productId = item['id'] ?? '';
          final matchProd = _myProducts.any((p) => p['id'] == productId);
          
          if (matchProd) {
            hasSellerItem = true;
            final itemPrice = double.tryParse(item['price']?.toString() ?? '0') ?? 0.0;
            final qty = int.tryParse(item['quantity']?.toString() ?? '0') ?? 0;
            sellerSubtotal += itemPrice * qty;
          }
        }

        if (hasSellerItem) {
          matchingOrders.add(doc);
          revenueSum += sellerSubtotal;
          if (data['status'] == 'placed' || data['status'] == 'shipped' || data['status'] == 'accepted' || data['status'] == 'assigned' || data['status'] == 'picked_up') {
            pendingSum++;
          }
        }
      }

      setState(() {
        _sellerOrders = matchingOrders;
        _totalRevenue = revenueSum;
        _pendingOrdersCount = pendingSum;
        _isLoadingOrders = false;
      });
    } catch (e) {
      setState(() => _isLoadingOrders = false);
    }
  }

  Future<void> _createNotification({
    required String userId,
    required String title,
    required String body,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': userId,
        'title': title,
        'body': body,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Error creating notification: $e");
    }
  }

  Future<void> _handleFarmerDecision(String orderId, Map<String, dynamic> orderData, bool accept) async {
    final buyerId = orderData['buyerId'] ?? orderData['userId'] ?? '';
    final newStatus = accept ? 'accepted' : 'declined';
    final msg = accept 
        ? 'Your order #$orderId has been accepted by the farmer. A delivery agent will claim it shortly!'
        : 'Your order #$orderId was declined by the farmer.';
    
    try {
      await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
        'status': newStatus,
      });
      
      if (buyerId.isNotEmpty) {
        await _createNotification(
          userId: buyerId,
          title: accept ? 'Order Accepted 🌾' : 'Order Declined ❌',
          body: msg,
        );
      }
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(accept ? 'Order Accepted!' : 'Order Declined'),
          backgroundColor: accept ? const Color(0xFF16A34A) : Colors.redAccent,
        ),
      );
      _fetchSellerOrders();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _deleteProduct(String productId) async {
    try {
      // Direct Firestore document deletion
      await FirebaseFirestore.instance.collection('products').doc(productId).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Crop listing deleted.'), backgroundColor: Colors.redAccent),
      );
      _fetchMyProducts();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final name = authProvider.userProfile?['displayName'] ?? 'Farmer';
    final email = authProvider.user?.email ?? '';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'U';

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
        title: const Text('👨‍🌾 Farmer Seller Portal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refresh_cw, color: Colors.white70),
            onPressed: _fetchSellerData,
          )
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF4ADE80),
          unselectedLabelColor: Colors.white38,
          indicatorColor: const Color(0xFF16A34A),
          tabs: const [
            Tab(icon: Icon(LucideIcons.shopping_bag), text: 'My Products'),
            Tab(icon: Icon(LucideIcons.clipboard_list), text: 'Seller Orders'),
          ],
        ),
      ),
      drawer: Drawer(
        backgroundColor: const Color(0xFF0A0A0A),
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF15803D), Color(0xFF1E3A8A)]),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(initials, style: const TextStyle(fontSize: 22, color: Color(0xFF15803D), fontWeight: FontWeight.bold)),
              ),
              accountName: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
              accountEmail: Text(email),
            ),
            ListTile(
              leading: const Icon(LucideIcons.layout_dashboard, color: Colors.white70),
              title: const Text('Seller Dashboard', style: TextStyle(color: Colors.white70)),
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
          _buildProductsTab(),
          _buildOrdersTab(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF16A34A),
        foregroundColor: Colors.white,
        onPressed: () async {
          final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddProductScreen()));
          if (result == true) {
            _fetchSellerData();
          }
        },
        child: const Icon(LucideIcons.plus),
      ),
    );
  }

  Widget _buildProductsTab() {
    return _isLoadingProducts
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF16A34A)))
        : Column(
            children: [
              _buildStatsBanner(),
              Expanded(
                child: _myProducts.isEmpty
                    ? const Center(child: Text('No listed products. Tap + to list crop.', style: TextStyle(color: Colors.white38)))
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        itemCount: _myProducts.length,
                        itemBuilder: (context, index) {
                          final product = _myProducts[index];
                          final id = product['id'] ?? '';
                          final name = product['name'] ?? 'Crop Item';
                          final price = product['price']?.toString() ?? '0';
                          final unit = product['unit'] ?? 'Kg';
                          final quantity = product['quantity']?.toString() ?? '0';
                          final imageUrl = product['imageUrl'];

                          return Card(
                            color: const Color(0xFF0F172A),
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Colors.white10)),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: imageUrl != null && imageUrl.toString().startsWith('http')
                                    ? Image.network(imageUrl, width: 60, height: 60, fit: BoxFit.cover)
                                    : Container(width: 60, height: 60, color: Colors.white10, child: const Icon(LucideIcons.image, color: Colors.white24)),
                              ),
                              title: Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text('Price: ₹$price / $unit', style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 13)),
                                  Text('Stock available: $quantity $unit', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(LucideIcons.trash_2, color: Colors.redAccent),
                                onPressed: () {
                                  _showDeleteConfirmDialog(id, name);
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

  Widget _buildOrdersTab() {
    return _isLoadingOrders
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF16A34A)))
        : _sellerOrders.isEmpty
            ? const Center(child: Text('No matching orders found.', style: TextStyle(color: Colors.white38)))
            : ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: _sellerOrders.length,
                itemBuilder: (context, index) {
                  final doc = _sellerOrders[index];
                  final data = doc.data() as Map<String, dynamic>?;
                  final id = doc.id;
                  final buyerName = data?['buyerName'] ?? 'Buyer';
                  final buyerPhone = data?['buyerPhone'] ?? '';
                  final address = data?['shippingAddress'] ?? '';
                  final subtotal = data?['subtotal']?.toString() ?? '0';
                  final status = data?['status'] ?? 'placed';

                  return Card(
                    color: const Color(0xFF0F172A),
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Colors.white10)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Order #$id', style: const TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.bold)),
                              _buildStatusBadge(status),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Divider(color: Colors.white10),
                          const SizedBox(height: 8),
                          Text('Buyer: $buyerName ($buyerPhone)', style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('Address: $address', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Total: ₹$subtotal', style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold, fontSize: 14)),
                              
                              // Order Action Buttons
                              if (status == 'placed')
                                Row(
                                  children: [
                                    ElevatedButton(
                                      onPressed: () => _handleFarmerDecision(id, data ?? {}, true),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF16A34A),
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      child: const Text('Accept'),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton(
                                      onPressed: () => _handleFarmerDecision(id, data ?? {}, false),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.redAccent,
                                        side: const BorderSide(color: Colors.redAccent),
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      child: const Text('Decline'),
                                    ),
                                  ],
                                )
                              else if (status == 'accepted')
                                const Text(
                                  'Awaiting Delivery Partner...',
                                  style: TextStyle(color: Colors.white54, fontSize: 12, fontStyle: FontStyle.italic),
                                )
                              else if (status == 'assigned')
                                Text(
                                  'Assigned: ${data?['deliveryPartnerName'] ?? "Agent"}',
                                  style: const TextStyle(color: Color(0xFF60A5FA), fontSize: 12, fontWeight: FontWeight.bold),
                                )
                              else if (status == 'picked_up')
                                Text(
                                  'Picked Up by: ${data?['deliveryPartnerName'] ?? "Agent"}',
                                  style: const TextStyle(color: Color(0xFFA78BFA), fontSize: 12, fontWeight: FontWeight.bold),
                                )
                              else if (status == 'delivered')
                                const Text(
                                  'Delivered 🎉',
                                  style: TextStyle(color: Color(0xFF34D399), fontSize: 12, fontWeight: FontWeight.bold),
                                )
                              else if (status == 'declined')
                                const Text(
                                  'Declined ❌',
                                  style: TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold),
                                )
                              else
                                const Text(
                                  'Completed',
                                  style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                            ],
                          )
                        ],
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
          _buildStatItem('Revenue Made', '₹${_totalRevenue.toStringAsFixed(0)}'),
          Container(width: 1, height: 40, color: Colors.white10),
          _buildStatItem('Pending Orders', '$_pendingOrdersCount'),
          Container(width: 1, height: 40, color: Colors.white10),
          _buildStatItem('My Listings', '${_myProducts.length} Crops'),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String val) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 11)),
        const SizedBox(height: 4),
        Text(val, style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg = Colors.white10;
    Color fg = Colors.white54;
    
    if (status == 'placed') {
      bg = const Color(0xFFEAB308).withOpacity(0.2);
      fg = const Color(0xFFFACC15);
    } else if (status == 'accepted') {
      bg = const Color(0xFF16A34A).withOpacity(0.2);
      fg = const Color(0xFF4ADE80);
    } else if (status == 'declined') {
      bg = const Color(0xFFEF4444).withOpacity(0.2);
      fg = const Color(0xFFF87171);
    } else if (status == 'assigned') {
      bg = const Color(0xFF3B82F6).withOpacity(0.2);
      fg = const Color(0xFF60A5FA);
    } else if (status == 'picked_up') {
      bg = const Color(0xFF8B5CF6).withOpacity(0.2);
      fg = const Color(0xFFA78BFA);
    } else if (status == 'delivered') {
      bg = const Color(0xFF10B981).withOpacity(0.2);
      fg = const Color(0xFF34D399);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(status.toUpperCase(), style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  void _showDeleteConfirmDialog(String id, String name) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          title: const Text('Delete listing?', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Text('Are you sure you want to delete the listing for "$name"?', style: const TextStyle(color: Colors.white70)),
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
              child: const Text('Delete'),
            )
          ],
        );
      },
    );
  }
}
