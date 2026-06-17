import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import '../../services/api_service.dart';
import '../../providers/auth_provider.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _imagePicker = ImagePicker();
  
  File? _imageFile;
  bool _uploadingImage = false;
  bool _savingProduct = false;
  
  String _name = "";
  String _description = "";
  String _category = "Vegetables";
  String _price = "";
  String _unit = "Kg";
  String _quantity = "";
  String _uploadedImageUrl = "";

  final List<String> _categories = ["Vegetables", "Fruits", "Grains", "Others"];
  final List<String> _units = ["Kg", "Quintal", "Box", "Bunch", "Pack"];

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(source: source, imageQuality: 70);
      if (picked != null) {
        setState(() {
          _imageFile = File(picked.path);
        });
        _uploadImageToCloudinary();
      }
    } catch (e) {
      _showSnackBar("Failed to select image.");
    }
  }

  Future<void> _uploadImageToCloudinary() async {
    if (_imageFile == null) return;

    setState(() {
      _uploadingImage = true;
    });

    try {
      final request = http.MultipartRequest('POST', Uri.parse('${ApiService.baseUrl}/upload-item-image'));
      request.files.add(await http.MultipartFile.fromPath('item_image', _imageFile!.path));
      
      final response = await request.send();
      if (response.statusCode == 200) {
        final resBody = await response.stream.bytesToString();
        final resData = jsonDecode(resBody);
        setState(() {
          _uploadedImageUrl = resData['imageUrl'] ?? '';
          _uploadingImage = false;
        });
        _showSnackBar("Product image uploaded successfully!");
      } else {
        setState(() {
          _uploadingImage = false;
          _imageFile = null;
        });
        _showSnackBar("Image upload failed (Error: ${response.statusCode})");
      }
    } catch (e) {
      setState(() {
        _uploadingImage = false;
        _imageFile = null;
      });
      _showSnackBar("Failed to upload image. Check server connectivity.");
    }
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_uploadedImageUrl.isEmpty && _uploadingImage) {
      _showSnackBar("Please wait for image upload to complete.");
      return;
    }

    setState(() {
      _savingProduct = true;
    });

    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final sellerName = auth.userProfile?['displayName'] ?? 'Farmer';
      final sellerId = auth.user?.uid ?? 'unknown';

      final response = await ApiService.post('/add-item', {
        'name': _name,
        'description': _description,
        'category': _category,
        'price': double.tryParse(_price) ?? 0.0,
        'unit': _unit,
        'quantity': int.tryParse(_quantity) ?? 0,
        'imageUrl': _uploadedImageUrl,
        'sellerName': sellerName,
        'sellerId': sellerId,
        'createdAt': DateTime.now().toIso8601String(),
      });

      if (response.statusCode == 201) {
        setState(() {
          _savingProduct = false;
        });
        _showSnackBar("Crop listing added to marketplace! 🎉");
        Navigator.pop(context, true); // Return success to reload marketplace
      } else {
        setState(() {
          _savingProduct = false;
        });
        _showSnackBar("Failed to list crop (Error: ${response.statusCode})");
      }
    } catch (e) {
      setState(() {
        _savingProduct = false;
      });
      _showSnackBar("Network error while listing crop.");
    }
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        title: const Text('🌾 Add Crop Listing', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Sell Produce details', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              
              // Image Upload Widget
              Center(
                child: GestureDetector(
                  onTap: () {
                    _showImageSourceDialog();
                  },
                  child: Container(
                    width: double.infinity,
                    height: 180,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white10),
                      image: _imageFile != null
                          ? DecorationImage(image: FileImage(_imageFile!), fit: BoxFit.cover)
                          : null,
                    ),
                    child: _imageFile == null
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(LucideIcons.camera, size: 36, color: Colors.white38),
                              SizedBox(height: 8),
                              Text('Tap to capture product photo', style: TextStyle(color: Colors.white38, fontSize: 12)),
                            ],
                          )
                        : _uploadingImage
                            ? Container(
                                color: Colors.black54,
                                child: const Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      CircularProgressIndicator(color: Color(0xFF16A34A)),
                                      SizedBox(height: 8),
                                      Text('Uploading photo to Cloudinary...', style: TextStyle(color: Colors.white, fontSize: 12)),
                                    ],
                                  ),
                                ),
                              )
                            : null,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              _buildInputField('Product Name', (v) => _name = v),
              const SizedBox(height: 12),
              _buildInputField('Description', (v) => _description = v),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Category', style: TextStyle(color: Colors.white38, fontSize: 11)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(12)),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _category,
                              dropdownColor: const Color(0xFF0F172A),
                              isExpanded: true,
                              items: _categories.map((c) {
                                return DropdownMenuItem<String>(value: c, child: Text(c, style: const TextStyle(color: Colors.white, fontSize: 13)));
                              }).toList(),
                              onChanged: (v) => setState(() => _category = v!),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Unit', style: TextStyle(color: Colors.white38, fontSize: 11)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(12)),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _unit,
                              dropdownColor: const Color(0xFF0F172A),
                              isExpanded: true,
                              items: _units.map((u) {
                                return DropdownMenuItem<String>(value: u, child: Text(u, style: const TextStyle(color: Colors.white, fontSize: 13)));
                              }).toList(),
                              onChanged: (v) => setState(() => _unit = v!),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(child: _buildInputField('Price (₹ per unit)', (v) => _price = v, keyboardType: TextInputType.number)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildInputField('Stock Quantity', (v) => _quantity = v, keyboardType: TextInputType.number)),
                ],
              ),
              
              const SizedBox(height: 32),
              
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _savingProduct ? null : _saveProduct,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.white12,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _savingProduct
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Add Crop Product', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20))),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(LucideIcons.camera, size: 28, color: Color(0xFF4ADE80)),
                      onPressed: () {
                        Navigator.pop(context);
                        _pickImage(ImageSource.camera);
                      },
                    ),
                    const Text('Camera', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(LucideIcons.image, size: 28, color: Color(0xFF4ADE80)),
                      onPressed: () {
                        Navigator.pop(context);
                        _pickImage(ImageSource.gallery);
                      },
                    ),
                    const Text('Gallery', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                )
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInputField(String label, Function(String) onChanged, {TextInputType keyboardType = TextInputType.text}) {
    return TextFormField(
      style: const TextStyle(color: Colors.white, fontSize: 14),
      keyboardType: keyboardType,
      validator: (v) => v!.isEmpty ? 'Field required' : null,
      onChanged: onChanged,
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
}
