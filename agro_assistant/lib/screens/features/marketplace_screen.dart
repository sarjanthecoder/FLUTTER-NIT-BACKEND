import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/api_service.dart';
import 'add_product_screen.dart';
import '../buyer/payment_screen.dart';

class MarketplaceScreen extends StatefulWidget {
  final bool showCartInitially;
  const MarketplaceScreen({super.key, this.showCartInitially = false});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  List<dynamic> _products = [];
  List<dynamic> _filteredProducts = [];
  bool _isLoading = true;
  String _selectedCategory = "All";
  String _searchQuery = "";
  
  // Cart State: Map of Product ID to Map representing item details + quantity
  final Map<String, Map<String, dynamic>> _cart = {};

  final List<String> _categories = ["All", "Vegetables", "Fruits", "Grains", "Others"];

  @override
  void initState() {
    super.initState();
    _fetchProducts();
    if (widget.showCartInitially) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showCartDrawer(context);
      });
    }
  }

  Future<void> _fetchProducts() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final response = await ApiService.get('/get-items');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _products = data;
          _filterProducts();
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
        _showErrorSnackBar("Failed to load products.");
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar("Failed to fetch products. Check backend server.");
    }
  }

  void _filterProducts() {
    setState(() {
      _filteredProducts = _products.where((product) {
        final matchCategory = _selectedCategory == "All" ||
            product['category']?.toString().toLowerCase() == _selectedCategory.toLowerCase();
        final matchSearch = product['name']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false;
        return matchCategory && matchSearch;
      }).toList();
    });
  }

  void _addToCart(Map<String, dynamic> product) {
    final productId = product['id'] ?? '';
    if (productId.isEmpty) return;

    setState(() {
      if (_cart.containsKey(productId)) {
        _cart[productId]!['quantity'] = (_cart[productId]!['quantity'] ?? 0) + 1;
      } else {
        _cart[productId] = {
          'id': productId,
          'name': product['name'] ?? 'Product',
          'price': double.tryParse(product['price']?.toString() ?? '0') ?? 0.0,
          'unit': product['unit'] ?? 'Kg',
          'imageUrl': product['imageUrl'],
          'quantity': 1,
        };
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added ${product['name']} to cart'),
        duration: const Duration(seconds: 1),
        backgroundColor: const Color(0xFF16A34A),
      ),
    );
  }

  void _removeFromCart(String productId) {
    setState(() {
      if (_cart.containsKey(productId)) {
        if (_cart[productId]!['quantity'] > 1) {
          _cart[productId]!['quantity'] = _cart[productId]!['quantity'] - 1;
        } else {
          _cart.remove(productId);
        }
      }
    });
  }

  double _getCartSubtotal() {
    double total = 0.0;
    _cart.forEach((k, item) {
      total += (item['price'] as double) * (item['quantity'] as int);
    });
    return total;
  }

  int _getCartCount() {
    int count = 0;
    _cart.forEach((k, item) {
      count += item['quantity'] as int;
    });
    return count;
  }

  void _showErrorSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        title: const Text('🛒 Agro Marketplace', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline, color: Colors.white70),
            tooltip: 'Upload Product',
            onPressed: () async {
              final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddProductScreen()));
              if (result == true) {
                _fetchProducts();
              }
            },
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(LucideIcons.shopping_cart, color: Colors.white),
                onPressed: () {
                  _showCartDrawer(context);
                },
              ),
              if (_getCartCount() > 0)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                    child: Text(
                      _getCartCount().toString(),
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                )
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              style: const TextStyle(color: Colors.white),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                  _filterProducts();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search fresh produce...',
                hintStyle: const TextStyle(color: Colors.white38),
                filled: true,
                fillColor: const Color(0xFF0F172A),
                prefixIcon: const Icon(LucideIcons.search, color: Colors.white38),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
            ),
          ),
          
          // Categories Scroll
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final isSelected = _selectedCategory == cat;
                return Container(
                  margin: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(cat, style: TextStyle(color: isSelected ? Colors.white : Colors.white70, fontSize: 13)),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = cat;
                        _filterProducts();
                      });
                    },
                    selectedColor: const Color(0xFF16A34A),
                    backgroundColor: const Color(0xFF0F172A),
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
              },
            ),
          ),
          
          const SizedBox(height: 16),

          // Product Listings Grid
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF16A34A)))
                : _filteredProducts.isEmpty
                    ? const Center(child: Text('No products found matching filters.', style: TextStyle(color: Colors.white54)))
                    : GridView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.72,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: _filteredProducts.length,
                        itemBuilder: (context, index) {
                          final product = _filteredProducts[index];
                          final name = product['name'] ?? 'Fresh Item';
                          final price = product['price']?.toString() ?? '0';
                          final unit = product['unit'] ?? 'Kg';
                          final seller = product['sellerName'] ?? 'Farmer';
                          final imageUrl = product['imageUrl'];

                          return Card(
                            color: const Color(0xFF0F172A),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Colors.white10)),
                            child: InkWell(
                              onTap: () => _showProductDetails(context, product),
                              borderRadius: BorderRadius.circular(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Product Image
                                  Expanded(
                                    child: Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: Colors.white10,
                                        borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), topRight: Radius.circular(16)),
                                        image: imageUrl != null && imageUrl.toString().startsWith('http')
                                            ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
                                            : null,
                                      ),
                                      child: imageUrl == null || !imageUrl.toString().startsWith('http')
                                          ? const Center(child: Icon(LucideIcons.image, color: Colors.white24, size: 36))
                                          : null,
                                    ),
                                  ),
                                  
                                  Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'By $seller',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(color: Colors.white38, fontSize: 11),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '₹$price / $unit',
                                              style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold, fontSize: 13),
                                            ),
                                            GestureDetector(
                                              onTap: () => _addToCart(product),
                                              child: Container(
                                                padding: const EdgeInsets.all(6),
                                                decoration: BoxDecoration(color: const Color(0xFF16A34A).withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                                                child: const Icon(LucideIcons.plus, size: 14, color: Color(0xFF4ADE80)),
                                              ),
                                            )
                                          ],
                                        )
                                      ],
                                    ),
                                  )
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  void _showProductDetails(BuildContext context, Map<String, dynamic> product) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
      ),
      builder: (context) {
        final imageUrl = product['imageUrl'];
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (imageUrl != null && imageUrl.toString().startsWith('http'))
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(imageUrl, height: 180, width: double.infinity, fit: BoxFit.cover),
                ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(product['name'] ?? 'Produce', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  Text('₹${product['price']} / ${product['unit']}', style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 4),
              Text('Category: ${product['category']}', style: const TextStyle(color: Colors.white38, fontSize: 12)),
              const SizedBox(height: 12),
              Text(product['description'] ?? 'No description provided.', style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4)),
              const SizedBox(height: 16),
              const Divider(color: Colors.white10),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(LucideIcons.user, color: Colors.white54, size: 16),
                  const SizedBox(width: 8),
                  Text('Seller: ${product['sellerName']}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _addToCart(product);
                  },
                  icon: const Icon(LucideIcons.shopping_cart, size: 16),
                  label: const Text('Add to Shopping Cart'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCartDrawer(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0A0A0A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.75,
              maxChildSize: 0.9,
              minChildSize: 0.5,
              expand: false,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🛒 Shopping Cart', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      
                      Expanded(
                        child: _cart.isEmpty
                            ? const Center(child: Text('Your cart is empty.', style: TextStyle(color: Colors.white38)))
                            : ListView.builder(
                                controller: scrollController,
                                itemCount: _cart.length,
                                itemBuilder: (context, index) {
                                  final key = _cart.keys.elementAt(index);
                                  final item = _cart[key]!;
                                  return Card(
                                    color: const Color(0xFF0F172A),
                                    margin: const EdgeInsets.only(bottom: 12),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12.0),
                                      child: Row(
                                        children: [
                                          Icon(LucideIcons.shopping_basket, color: Colors.green.shade400),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(item['name'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                                                Text('₹${item['price']} / ${item['unit']}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                              ],
                                            ),
                                          ),
                                          Row(
                                            children: [
                                              IconButton(
                                                icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 20),
                                                onPressed: () {
                                                  _removeFromCart(key);
                                                  setModalState(() {});
                                                  setState(() {});
                                                },
                                              ),
                                              Text(item['quantity'].toString(), style: const TextStyle(color: Colors.white, fontSize: 14)),
                                              IconButton(
                                                icon: const Icon(Icons.add_circle_outline, color: Color(0xFF16A34A), size: 20),
                                                onPressed: () {
                                                  final prod = _products.firstWhere((p) => p['id'] == key);
                                                  _addToCart(prod);
                                                  setModalState(() {});
                                                  setState(() {});
                                                },
                                              ),
                                            ],
                                          )
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      
                      const Divider(color: Colors.white10),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal', style: TextStyle(color: Colors.white54, fontSize: 14)),
                          Text('₹${_getCartSubtotal().toStringAsFixed(2)}', style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _cart.isEmpty 
                              ? null 
                              : () {
                                  Navigator.pop(context);
                                  _checkoutFlow(context);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF16A34A),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: Colors.white12,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Proceed to Checkout'),
                        ),
                      )
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  // Multi-step Checkout Address Sheet + Razorpay Orders + Firestore Save
  void _checkoutFlow(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();
    final cityController = TextEditingController();
    final stateController = TextEditingController();
    final pinController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Delivery Checkout details', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  
                  _buildTextFormField(nameController, 'Full Name'),
                  const SizedBox(height: 12),
                  _buildTextFormField(phoneController, 'Phone Number', keyboardType: TextInputType.phone),
                  const SizedBox(height: 12),
                  _buildTextFormField(addressController, 'Shipping Address'),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _buildTextFormField(cityController, 'City')),
                      const SizedBox(width: 12),
                      Expanded(child: _buildTextFormField(stateController, 'State')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildTextFormField(pinController, 'Pincode', keyboardType: TextInputType.number),
                  
                  const SizedBox(height: 24),
                  const Divider(color: Colors.white10),
                  const SizedBox(height: 8),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Amount', style: TextStyle(color: Colors.white54, fontSize: 13)),
                      Text('₹${_getCartSubtotal().toStringAsFixed(2)}', style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (formKey.currentState!.validate()) {
                          Navigator.pop(context);
                          _processPayment(
                            context,
                            name: nameController.text,
                            phone: phoneController.text,
                            address: '${addressController.text}, ${cityController.text}, ${stateController.text} - ${pinController.text}',
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Pay with Razorpay (Mock)'),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTextFormField(TextEditingController controller, String label, {TextInputType keyboardType = TextInputType.text}) {
    return TextFormField(
      controller: controller,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      keyboardType: keyboardType,
      validator: (v) => v!.isEmpty ? 'Field required' : null,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white38, fontSize: 12),
        filled: true,
        fillColor: const Color(0xFF0F172A),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  Future<void> _processPayment(BuildContext context, {required String name, required String phone, required String address}) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator(color: Color(0xFF16A34A))),
    );

    try {
      final totalPaise = (_getCartSubtotal() * 100).round();
      final orderResponse = await ApiService.post('/create-razorpay-order', {
        'amount': totalPaise,
        'receipt': 'rec_${DateTime.now().millisecondsSinceEpoch}',
      });

      Navigator.pop(context); // Close spinner

      if (orderResponse.statusCode == 200) {
        final orderData = jsonDecode(orderResponse.body);
        final orderId = orderData['order_id'] ?? '';
        final orderItems = _cart.values.toList();

        if (mounted) {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PaymentScreen(
                amount: _getCartSubtotal(),
                orderId: orderId,
                name: name,
                phone: phone,
                address: address,
                cartItems: orderItems,
              ),
            ),
          );

          if (result == true) {
            setState(() {
              _cart.clear();
            });
          }
        }
      } else {
        _showErrorSnackBar("Failed to create Razorpay Order Session.");
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar("An error occurred during checkout processing.");
      }
    }
  }
}
