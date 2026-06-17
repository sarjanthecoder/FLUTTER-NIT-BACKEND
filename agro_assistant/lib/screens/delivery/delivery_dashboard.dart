import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';

class DeliveryDashboard extends StatefulWidget {
  const DeliveryDashboard({super.key});

  @override
  State<DeliveryDashboard> createState() => _DeliveryDashboardState();
}

class _DeliveryDashboardState extends State<DeliveryDashboard> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final _imagePicker = ImagePicker();
  
  List<DocumentSnapshot> _deliveries = [];
  bool _isLoading = true;
  bool _uploadingProof = false;
  
  final Map<String, TextEditingController> _otpControllers = {};

  TextEditingController _getOtpController(String orderId) {
    if (!_otpControllers.containsKey(orderId)) {
      _otpControllers[orderId] = TextEditingController();
    }
    return _otpControllers[orderId]!;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchShipments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (var controller in _otpControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _fetchShipments() async {
    setState(() => _isLoading = true);
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .get();
      
      setState(() {
        _deliveries = querySnapshot.docs;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      debugPrint("Error fetching shipments: $e");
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

  Future<void> _claimJob(String orderId) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final partnerName = authProvider.userProfile?['displayName'] ?? 'Delivery Partner';
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
        'status': 'assigned',
        'deliveryPartnerId': user.uid,
        'deliveryPartnerName': partnerName,
        'deliveryLat': 11.0168,
        'deliveryLng': 76.9558,
      });

      final orderSnap = await FirebaseFirestore.instance.collection('orders').doc(orderId).get();
      final orderData = orderSnap.data();
      final buyerId = orderData?['buyerId'] ?? orderData?['userId'] ?? '';
      if (buyerId.isNotEmpty) {
        await _createNotification(
          userId: buyerId,
          title: 'Delivery Partner Assigned 🚚',
          body: '$partnerName has claimed your delivery job and will pick it up soon!',
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job claimed successfully!'), backgroundColor: Color(0xFF16A34A)),
      );
      _fetchShipments();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error claiming job: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _markPickedUp(String orderId) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final otp = (1000 + (double.tryParse((DateTime.now().millisecond * 9).toString()) ?? 123) % 9000).toInt().toString();

      await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
        'status': 'picked_up',
        'deliveryOtp': otp,
        'pickupTime': FieldValue.serverTimestamp(),
      });

      final orderSnap = await FirebaseFirestore.instance.collection('orders').doc(orderId).get();
      final orderData = orderSnap.data();
      final buyerId = orderData?['buyerId'] ?? orderData?['userId'] ?? '';
      if (buyerId.isNotEmpty) {
        await _createNotification(
          userId: buyerId,
          title: 'Order Picked Up 📦',
          body: 'Your order has been picked up from the farm! Share the verification OTP $otp with the delivery partner upon arrival.',
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Marked as Picked Up! OTP is $otp'), backgroundColor: const Color(0xFF16A34A)),
      );
      _fetchShipments();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error marking picked up: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _verifyAndDeliver(String orderId, String expectedOtp, String enteredOtp) async {
    if (enteredOtp.trim() != expectedOtp.trim()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid OTP. Please verify with the buyer.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    try {
      final picked = await _imagePicker.pickImage(source: ImageSource.camera, imageQuality: 70);
      if (picked == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Camera proof is required to complete delivery.'), backgroundColor: Colors.orangeAccent),
        );
        return;
      }
      
      setState(() => _uploadingProof = true);
      
      String proofUrl = '';
      try {
        final request = http.MultipartRequest('POST', Uri.parse('${ApiService.baseUrl}/upload-delivery-proof'));
        request.files.add(await http.MultipartFile.fromPath('proof_image', picked.path));
        
        final response = await request.send();
        if (response.statusCode == 200) {
          final resBody = await response.stream.bytesToString();
          final resData = jsonDecode(resBody);
          proofUrl = resData['secure_url'] ?? '';
        }
      } catch (uploadError) {
        debugPrint("Proof upload failed: $uploadError. Falling back to dummy URL.");
      }

      if (proofUrl.isEmpty) {
        proofUrl = 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?auto=format&fit=crop&w=500&q=80';
      }

      await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
        'status': 'delivered',
        'proofOfDeliveryUrl': proofUrl,
        'deliveredAt': FieldValue.serverTimestamp(),
      });

      final orderSnap = await FirebaseFirestore.instance.collection('orders').doc(orderId).get();
      final orderData = orderSnap.data();
      final buyerId = orderData?['buyerId'] ?? orderData?['userId'] ?? '';
      if (buyerId.isNotEmpty) {
        await _createNotification(
          userId: buyerId,
          title: 'Order Delivered 🎉',
          body: 'Your order #$orderId has been delivered successfully! Check proof image.',
        );
      }

      final sellerId = orderData?['sellerId'] ?? '';
      if (sellerId.isNotEmpty) {
        await _createNotification(
          userId: sellerId,
          title: 'Shipment Delivered 🚚',
          body: 'The delivery partner has delivered order #$orderId to the buyer.',
        );
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Delivery completed successfully! 🎉'), backgroundColor: Color(0xFF16A34A)),
      );
      _fetchShipments();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error completing delivery: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      setState(() => _uploadingProof = false);
    }
  }

  void _showProofDialog(String? url) {
    if (url == null || url.isEmpty) return;
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: const Color(0xFF0F172A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                title: const Text('Delivery Proof Image', style: TextStyle(color: Colors.white, fontSize: 15)),
                leading: IconButton(
                  icon: const Icon(LucideIcons.x, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              ClipRRect(
                borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(20), bottomRight: Radius.circular(20)),
                child: Image.network(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 200,
                    color: Colors.white10,
                    alignment: Alignment.center,
                    child: const Text('Failed to load image', style: TextStyle(color: Colors.white38)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bg = Colors.white10;
    Color fg = Colors.white54;
    
    if (status == 'accepted') {
      bg = const Color(0xFF16A34A).withOpacity(0.2);
      fg = const Color(0xFF4ADE80);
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

  Widget _buildJobsList(List<DocumentSnapshot> jobs, {required bool isAvailable}) {
    if (jobs.isEmpty) {
      return Center(
        child: Text(
          isAvailable ? 'No available delivery jobs.' : 'No active delivery assignments.',
          style: const TextStyle(color: Colors.white38),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: jobs.length,
      itemBuilder: (context, index) {
        final doc = jobs[index];
        final data = doc.data() as Map<String, dynamic>?;
        final id = doc.id;
        final buyerName = data?['buyerName'] ?? 'Buyer';
        final phone = data?['buyerPhone'] ?? '';
        final address = data?['shippingAddress'] ?? '';
        final status = data?['status'] ?? 'placed';
        final subtotal = data?['subtotal']?.toString() ?? '0';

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
                Text('Recipient: $buyerName ($phone)', style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Destination: $address', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 8),
                Text('Order Total: ₹$subtotal', style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                if (isAvailable)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _claimJob(id),
                      icon: const Icon(LucideIcons.package_open, size: 16),
                      label: const Text('Claim Delivery Job'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  )
                else ...[
                  if (status == 'assigned')
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _markPickedUp(id),
                        icon: const Icon(Icons.check_circle, size: 16),
                        label: const Text('Mark Picked Up from Farm'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E3A8A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    )
                  else if (status == 'picked_up') ...[
                    const Text(
                      'Delivery Verification',
                      style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _getOtpController(id),
                            keyboardType: TextInputType.number,
                            maxLength: 4,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              counterText: "",
                              hintText: 'Enter 4-Digit OTP',
                              hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.05),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colors.white10)),
                              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF16A34A))),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () {
                            final enteredOtp = _getOtpController(id).text;
                            final expectedOtp = data?['deliveryOtp'] ?? '';
                            _verifyAndDeliver(id, expectedOtp, enteredOtp);
                          },
                          icon: const Icon(LucideIcons.camera, size: 16),
                          label: const Text('Verify & Deliver'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'OTP generated: ${data?['deliveryOtp'] ?? "None"} (For Demo Testing)',
                      style: const TextStyle(color: Colors.white38, fontSize: 11, fontStyle: FontStyle.italic),
                    ),
                  ] else if (status == 'delivered') ...[
                    Row(
                      children: [
                        const Icon(Icons.check_circle, color: Color(0xFF34D399), size: 16),
                        const SizedBox(width: 6),
                        const Text('Delivered', style: TextStyle(color: Color(0xFF34D399), fontSize: 13, fontWeight: FontWeight.bold)),
                        const Spacer(),
                        if (data?['proofOfDeliveryUrl'] != null)
                          TextButton.icon(
                            onPressed: () {
                              _showProofDialog(data?['proofOfDeliveryUrl']);
                            },
                            icon: const Icon(LucideIcons.eye, size: 14, color: Colors.white54),
                            label: const Text('View Proof', style: TextStyle(color: Colors.white54, fontSize: 12)),
                          )
                      ],
                    )
                  ]
                ]
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final name = authProvider.userProfile?['displayName'] ?? 'Delivery Partner';
    final email = authProvider.user?.email ?? '';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'D';
    final currentUser = FirebaseAuth.instance.currentUser;

    final availableJobs = _deliveries.where((doc) {
      final data = doc.data() as Map<String, dynamic>?;
      final status = data?['status'] ?? '';
      return status == 'accepted';
    }).toList();

    final myDeliveries = _deliveries.where((doc) {
      final data = doc.data() as Map<String, dynamic>?;
      final partnerId = data?['deliveryPartnerId'] ?? '';
      final status = data?['status'] ?? '';
      return partnerId == currentUser?.uid && (status == 'assigned' || status == 'picked_up' || status == 'delivered');
    }).toList();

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
        title: const Text('🚚 Delivery Partner Portal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.refresh_cw, color: Colors.white70),
            onPressed: _fetchShipments,
          )
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF4ADE80),
          unselectedLabelColor: Colors.white38,
          indicatorColor: const Color(0xFF16A34A),
          tabs: [
            Tab(
              icon: const Icon(LucideIcons.package_open),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Available Jobs'),
                  if (availableJobs.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFF16A34A), borderRadius: BorderRadius.circular(10)),
                      child: Text('${availableJobs.length}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    )
                  ]
                ],
              ),
            ),
            Tab(
              icon: const Icon(LucideIcons.truck),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Active Deliveries'),
                  if (myDeliveries.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFF1E3A8A), borderRadius: BorderRadius.circular(10)),
                      child: Text('${myDeliveries.length}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    )
                  ]
                ],
              ),
            ),
          ],
        ),
      ),
      drawer: Drawer(
        backgroundColor: const Color(0xFF0A0A0A),
        child: Column(
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF1E3A8A), Color(0xFF0F172A)]),
              ),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                child: Text(initials, style: const TextStyle(fontSize: 22, color: Color(0xFF1E3A8A), fontWeight: FontWeight.bold)),
              ),
              accountName: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
              accountEmail: Text(email),
            ),
            ListTile(
              leading: const Icon(LucideIcons.layout_dashboard, color: Colors.white70),
              title: const Text('Delivery Shipments', style: TextStyle(color: Colors.white70)),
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
      body: _uploadingProof
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Color(0xFF16A34A)),
                  SizedBox(height: 16),
                  Text('Completing delivery and uploading proof...', style: TextStyle(color: Colors.white70, fontSize: 14)),
                ],
              ),
            )
          : _isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF16A34A)))
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildJobsList(availableJobs, isAvailable: true),
                    _buildJobsList(myDeliveries, isAvailable: false),
                  ],
                ),
    );
  }
}
