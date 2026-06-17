import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';

class AgroLoanScreen extends StatefulWidget {
  const AgroLoanScreen({super.key});

  @override
  State<AgroLoanScreen> createState() => _AgroLoanScreenState();
}

class _AgroLoanScreenState extends State<AgroLoanScreen> {
  int _currentStep = 1;
  bool _submitting = false;
  bool _submitted = false;

  // Form Fields
  final _formKey1 = GlobalKey<FormState>();
  final _formKey2 = GlobalKey<FormState>();

  String _fullName = "";
  String _phone = "";
  String _aadhar = "";
  String _address = "";
  String _city = "";
  String _state = "";
  String _pincode = "";

  String _landArea = "";
  String _landUnit = "Acres";
  String _farmType = "Own";
  String _loanType = "kisan_credit";
  String _loanAmount = "";
  String _purpose = "";
  String _repaymentPeriod = "12";

  String _bankName = "";
  String _accountNumber = "";
  String _ifscCode = "";

  bool _agree = false;
  bool _panUploaded = false;
  bool _bankStatementUploaded = false;

  final List<Map<String, String>> _loanTypes = [
    { 'id': 'kisan_credit', 'label': 'Kisan Credit Card', 'desc': 'Short-term crop loans at low interest', 'rate': '4%', 'max': '₹3,00,000' },
    { 'id': 'term_loan', 'label': 'Agriculture Term Loan', 'desc': 'For equipment, irrigation, land development', 'rate': '7%', 'max': '₹10,00,000' },
    { 'id': 'gold_loan', 'label': 'Gold/Jewel Loan', 'desc': 'Against gold ornaments — quick disbursement', 'rate': '8.5%', 'max': '₹20,00,000' },
    { 'id': 'pm_kisan', 'label': 'PM-KISAN Scheme', 'desc': 'Government income support ₹6,000/year', 'rate': '0%', 'max': '₹6,000/year' },
    { 'id': 'warehouse', 'label': 'Warehouse Receipt Loan', 'desc': 'Against stored agricultural produce', 'rate': '6%', 'max': '₹5,00,000' },
  ];

  @override
  void initState() {
    super.initState();
    // Pre-populate user details from auth provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.userProfile != null) {
        setState(() {
          _fullName = auth.userProfile?['displayName'] ?? '';
          _phone = auth.userProfile?['phone'] ?? '';
          _city = auth.userProfile?['address']?['city'] ?? '';
          _state = auth.userProfile?['address']?['state'] ?? '';
          _pincode = auth.userProfile?['address']?['pincode'] ?? '';
        });
      }
    });
  }

  int _calculateEmi() {
    final loanAmountVal = double.tryParse(_loanAmount) ?? 0.0;
    final typeData = _loanTypes.firstWhere((element) => element['id'] == _loanType);
    final rateStr = typeData['rate']!.replaceAll('%', '');
    final rateVal = double.tryParse(rateStr) ?? 0.0;
    
    if (loanAmountVal <= 0 || rateVal <= 0) return 0;
    
    final r = rateVal / 100 / 12;
    final n = int.tryParse(_repaymentPeriod) ?? 12;
    if (r == 0) return (loanAmountVal / n).round();
    
    final emi = (loanAmountVal * r * pow(1 + r, n)) / (pow(1 + r, n) - 1);
    return emi.round();
  }

  Future<void> _submitApplication() async {
    if (!_agree) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please accept the declaration terms.'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    setState(() {
      _submitting = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      final selectedLoan = _loanTypes.firstWhere((l) => l['id'] == _loanType);

      await FirebaseFirestore.instance.collection('loanApplications').add({
        'userId': user?.uid,
        'userName': _fullName,
        'phone': _phone,
        'aadhar': _aadhar,
        'address': '$_address, $_city, $_state - $_pincode',
        'landArea': '$_landArea $_landUnit',
        'farmType': _farmType,
        'loanType': selectedLoan['label'],
        'loanAmount': _loanAmount,
        'purpose': _purpose,
        'repaymentPeriod': '$_repaymentPeriod months',
        'bankName': _bankName,
        'accountNumber': _accountNumber,
        'ifscCode': _ifscCode,
        'status': 'submitted',
        'estimatedEmi': _calculateEmi(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _submitting = false;
        _submitted = true;
      });
    } catch (e) {
      setState(() {
        _submitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit application: $e'), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_submitted) {
      final selectedLoan = _loanTypes.firstWhere((l) => l['id'] == _loanType);
      return Scaffold(
        backgroundColor: const Color(0xFF050505),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(color: const Color(0xFF16A34A).withOpacity(0.2), borderRadius: BorderRadius.circular(40)),
                  child: const Icon(Icons.check_circle_outline, size: 48, color: Color(0xFF4ADE80)),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Application Submitted!',
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your micro-loan application for ${selectedLoan['label']} has been received.',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Column(
                    children: [
                      _buildSummaryRow('Loan Type', selectedLoan['label']!),
                      const SizedBox(height: 8),
                      _buildSummaryRow('Amount Requested', '₹$_loanAmount'),
                      const SizedBox(height: 8),
                      _buildSummaryRow('Repayment Period', '$_repaymentPeriod Months'),
                      const SizedBox(height: 8),
                      _buildSummaryRow('Estimated EMI', '₹${_calculateEmi().toString()}/month', highlight: true),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Card(
                  color: Color(0xFF1E293B),
                  margin: EdgeInsets.symmetric(vertical: 8),
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• Our credit team will verify your KYC details.', style: TextStyle(color: Colors.white70, fontSize: 13)),
                        SizedBox(height: 6),
                        Text('• You will receive a call in 2-3 working days.', style: TextStyle(color: Colors.white70, fontSize: 13)),
                        SizedBox(height: 6),
                        Text('• Micro loan interest rates are fixed per scheme.', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _submitted = false;
                      _currentStep = 1;
                      _aadhar = "";
                      _address = "";
                      _landArea = "";
                      _loanAmount = "";
                      _purpose = "";
                      _bankName = "";
                      _accountNumber = "";
                      _ifscCode = "";
                      _agree = false;
                      _panUploaded = false;
                      _bankStatementUploaded = false;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Apply for Another Loan'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF050505),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0A),
        elevation: 0,
        title: const Text('🏦 Micro Agri Loan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrow_left, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Step Indicators
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            color: const Color(0xFF0A0A0A),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStepBubble(1, 'Personal', LucideIcons.user),
                _buildStepLine(1),
                _buildStepBubble(2, 'Scheme', LucideIcons.landmark),
                _buildStepLine(2),
                _buildStepBubble(3, 'KYC Upload', LucideIcons.file_text),
                _buildStepLine(3),
                _buildStepBubble(4, 'Submit', Icons.check_circle_outline),
              ],
            ),
          ),
          
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(24.0),
              child: _buildStepContent(),
            ),
          ),
          
          // Navigation Actions
          _buildNavigationRow(),
        ],
      ),
    );
  }

  Widget _buildStepBubble(int stepNum, String title, IconData icon) {
    final isActive = _currentStep == stepNum;
    final isDone = _currentStep > stepNum;
    return Column(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: isDone 
                ? const Color(0xFF16A34A) 
                : isActive 
                    ? const Color(0xFF16A34A).withOpacity(0.2) 
                    : const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isActive ? const Color(0xFF4ADE80) : Colors.transparent),
          ),
          child: Icon(
            isDone ? LucideIcons.check : icon,
            size: 18,
            color: isDone || isActive ? Colors.white : Colors.white38,
          ),
        ),
        const SizedBox(height: 6),
        Text(title, style: TextStyle(color: isActive ? Colors.white : Colors.white38, fontSize: 10)),
      ],
    );
  }

  Widget _buildStepLine(int afterStep) {
    final isDone = _currentStep > afterStep;
    return Expanded(
      child: Container(
        height: 2,
        color: isDone ? const Color(0xFF16A34A) : Colors.white12,
        margin: const EdgeInsets.only(bottom: 16),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_currentStep) {
      case 1:
        return _buildStep1Form();
      case 2:
        return _buildStep2Form();
      case 3:
        return _buildStep3Form();
      case 4:
        return _buildStep4Review();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildStep1Form() {
    return Form(
      key: _formKey1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Personal & Contact Info', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildInputField('Full Name (as in Aadhar)', (v) => _fullName = v, initialValue: _fullName, validator: (v) => v!.isEmpty ? 'Enter name' : null),
          const SizedBox(height: 12),
          _buildInputField('Phone Number', (v) => _phone = v, initialValue: _phone, keyboardType: TextInputType.phone, validator: (v) => v!.length < 10 ? 'Enter valid phone' : null),
          const SizedBox(height: 12),
          _buildInputField('Aadhar Number', (v) => _aadhar = v, initialValue: _aadhar, keyboardType: TextInputType.number, validator: (v) => v!.length != 12 ? 'Enter 12-digit Aadhar' : null),
          const SizedBox(height: 12),
          _buildInputField('Residential Address', (v) => _address = v, initialValue: _address, validator: (v) => v!.isEmpty ? 'Enter address' : null),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildInputField('City', (v) => _city = v, initialValue: _city, validator: (v) => v!.isEmpty ? 'Required' : null)),
              const SizedBox(width: 12),
              Expanded(child: _buildInputField('State', (v) => _state = v, initialValue: _state, validator: (v) => v!.isEmpty ? 'Required' : null)),
            ],
          ),
          const SizedBox(height: 12),
          _buildInputField('Pincode', (v) => _pincode = v, initialValue: _pincode, keyboardType: TextInputType.number, validator: (v) => v!.length < 6 ? 'Enter pincode' : null),
        ],
      ),
    );
  }

  Widget _buildStep2Form() {
    return Form(
      key: _formKey2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Loan Scheme & Land Details', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          
          // Loan Type Selection Dropdown
          const Text('Select Loan Type', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(12)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _loanType,
                dropdownColor: const Color(0xFF0F172A),
                icon: const Icon(LucideIcons.chevron_down, color: Colors.white54),
                isExpanded: true,
                items: _loanTypes.map((scheme) {
                  return DropdownMenuItem<String>(
                    value: scheme['id'],
                    child: Text('${scheme['label']} (Rate: ${scheme['rate']})', style: const TextStyle(color: Colors.white)),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _loanType = val);
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Selected Scheme Details Panel
          _buildSchemeCard(),
          const SizedBox(height: 16),

          _buildInputField('Loan Amount Requested (INR)', (v) => _loanAmount = v, initialValue: _loanAmount, keyboardType: TextInputType.number, validator: (v) {
            final amt = double.tryParse(v ?? '') ?? 0;
            if (amt <= 0) return 'Enter valid amount';
            return null;
          }),
          const SizedBox(height: 12),
          
          // Repayment periods
          const Text('Repayment Period (Months)', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(12)),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _repaymentPeriod,
                dropdownColor: const Color(0xFF0F172A),
                icon: const Icon(LucideIcons.chevron_down, color: Colors.white54),
                isExpanded: true,
                items: ['6', '12', '24', '36', '60'].map((m) {
                  return DropdownMenuItem<String>(
                    value: m,
                    child: Text('$m Months', style: const TextStyle(color: Colors.white)),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _repaymentPeriod = val);
                },
              ),
            ),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(child: _buildInputField('Farm Land Area', (v) => _landArea = v, initialValue: _landArea, keyboardType: TextInputType.number, validator: (v) => v!.isEmpty ? 'Required' : null)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Unit', style: TextStyle(color: Colors.white70, fontSize: 11)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(12)),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _landUnit,
                          dropdownColor: const Color(0xFF0F172A),
                          items: ['Acres', 'Cents', 'Hectares'].map((u) {
                            return DropdownMenuItem<String>(value: u, child: Text(u, style: const TextStyle(color: Colors.white)));
                          }).toList(),
                          onChanged: (v) => setState(() => _landUnit = v!),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInputField('Loan Purpose / Details', (v) => _purpose = v, initialValue: _purpose, validator: (v) => v!.isEmpty ? 'Required' : null),
        ],
      ),
    );
  }

  Widget _buildSchemeCard() {
    final scheme = _loanTypes.firstWhere((l) => l['id'] == _loanType);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF16A34A).withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(scheme['label']!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 4),
          Text(scheme['desc']!, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMetricText('Interest Rate', scheme['rate']!),
              _buildMetricText('Max Limit', scheme['max']!),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildMetricText(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white38, fontSize: 10)),
        Text(val, style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }

  Widget _buildStep3Form() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('KYC Document Submission', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text(
          'Please confirm upload status of files from your device. You can simulate file uploads below.',
          style: TextStyle(color: Colors.white54, fontSize: 13),
        ),
        const SizedBox(height: 24),
        
        // PAN Card Upload Row
        _buildUploadRow(
          title: 'PAN Card PDF / Image',
          isUploaded: _panUploaded,
          onTap: () {
            setState(() {
              _panUploaded = !_panUploaded;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(_panUploaded ? 'PAN Card uploaded successfully.' : 'PAN Card upload cleared.')),
            );
          },
        ),
        const SizedBox(height: 16),
        
        // Bank Statement Upload Row
        _buildUploadRow(
          title: '6-Month Bank Statement PDF',
          isUploaded: _bankStatementUploaded,
          onTap: () {
            setState(() {
              _bankStatementUploaded = !_bankStatementUploaded;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(_bankStatementUploaded ? 'Bank statement uploaded successfully.' : 'Bank statement upload cleared.')),
            );
          },
        ),
        
        const SizedBox(height: 32),
        const Text('Disbursement Account Details', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        _buildInputField('Bank Name', (v) => _bankName = v, initialValue: _bankName),
        const SizedBox(height: 12),
        _buildInputField('Account Number', (v) => _accountNumber = v, initialValue: _accountNumber, keyboardType: TextInputType.number),
        const SizedBox(height: 12),
        _buildInputField('IFSC Code', (v) => _ifscCode = v, initialValue: _ifscCode),
      ],
    );
  }

  Widget _buildUploadRow({required String title, required bool isUploaded, required VoidCallback onTap}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isUploaded ? const Color(0xFF16A34A).withOpacity(0.5) : Colors.white12),
      ),
      child: Row(
        children: [
          Icon(isUploaded ? Icons.check_circle_outline : LucideIcons.file, color: isUploaded ? const Color(0xFF4ADE80) : Colors.white54),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                Text(isUploaded ? 'File attached' : 'No file selected', style: TextStyle(color: isUploaded ? const Color(0xFF4ADE80) : Colors.white38, fontSize: 11)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: onTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: isUploaded ? Colors.redAccent.withOpacity(0.2) : const Color(0xFF1E293B),
              foregroundColor: isUploaded ? Colors.redAccent : Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(isUploaded ? 'Remove' : 'Select'),
          ),
        ],
      ),
    );
  }

  Widget _buildStep4Review() {
    final selectedLoan = _loanTypes.firstWhere((l) => l['id'] == _loanType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Review Application', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        
        _buildReviewSection('Personal Information', [
          _buildReviewRow('Full Name', _fullName),
          _buildReviewRow('Phone', _phone),
          _buildReviewRow('Aadhar', _aadhar),
          _buildReviewRow('Address', '$_address, $_city, $_state - $_pincode'),
        ]),
        const SizedBox(height: 16),

        _buildReviewSection('Loan Details', [
          _buildReviewRow('Scheme Type', selectedLoan['label']!),
          _buildReviewRow('Amount Requested', '₹$_loanAmount'),
          _buildReviewRow('Period', '$_repaymentPeriod Months'),
          _buildReviewRow('Land Area', '$_landArea $_landUnit ($_farmType)'),
          _buildReviewRow('Estimated EMI', '₹${_calculateEmi().toString()}/month', highlight: true),
        ]),
        const SizedBox(height: 16),

        _buildReviewSection('Account Details', [
          _buildReviewRow('Bank Name', _bankName),
          _buildReviewRow('Account', _accountNumber),
          _buildReviewRow('IFSC', _ifscCode),
          _buildReviewRow('PAN Attached', _panUploaded ? 'Yes' : 'No'),
          _buildReviewRow('Statements Attached', _bankStatementUploaded ? 'Yes' : 'No'),
        ]),
        
        const SizedBox(height: 24),
        Row(
          children: [
            Checkbox(
              value: _agree,
              activeColor: const Color(0xFF16A34A),
              onChanged: (v) => setState(() => _agree = v!),
            ),
            const Expanded(
              child: Text(
                'I declare that the details provided are correct and I authorize Agro Credit partners to verify my records.',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildReviewSection(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Color(0xFF4ADE80), fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildReviewRow(String label, String val, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white38, fontSize: 12)),
          const SizedBox(width: 20),
          Expanded(
            child: Text(
              val.isEmpty ? 'N/A' : val,
              style: TextStyle(
                color: highlight ? const Color(0xFF4ADE80) : Colors.white70,
                fontSize: 12,
                fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String val, {bool highlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 13)),
        Text(
          val,
          style: TextStyle(
            color: highlight ? const Color(0xFF4ADE80) : Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: highlight ? 15 : 13,
          ),
        ),
      ],
    );
  }

  Widget _buildInputField(
    String label, 
    Function(String) onChanged, {
    String initialValue = "",
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      initialValue: initialValue,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      keyboardType: keyboardType,
      validator: validator,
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

  Widget _buildNavigationRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      color: const Color(0xFF0A0A0A),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentStep > 1)
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _currentStep--;
                });
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white70,
                side: const BorderSide(color: Colors.white24),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              ),
              icon: const Icon(LucideIcons.chevron_left, size: 16),
              label: const Text('Back'),
            )
          else
            const SizedBox.shrink(),
          
          ElevatedButton(
            onPressed: _submitting 
                ? null 
                : () {
                    if (_currentStep == 1) {
                      if (_formKey1.currentState!.validate()) {
                        setState(() => _currentStep++);
                      }
                    } else if (_currentStep == 2) {
                      if (_formKey2.currentState!.validate()) {
                        setState(() => _currentStep++);
                      }
                    } else if (_currentStep == 3) {
                      setState(() => _currentStep++);
                    } else if (_currentStep == 4) {
                      _submitApplication();
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF16A34A),
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.white12,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            ),
            child: _submitting
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_currentStep == 4 ? 'Submit Application' : 'Continue'),
                      if (_currentStep < 4) const SizedBox(width: 6),
                      if (_currentStep < 4) const Icon(LucideIcons.chevron_right, size: 16),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
