import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:simpari_revamp/core/theme/app_colors.dart';
import 'package:simpari_revamp/core/utils/currency_util.dart';
import 'package:simpari_revamp/features/auth/presentation/pages/login_page.dart';

class TaxCheckPage extends StatefulWidget {
  const TaxCheckPage({super.key});

  @override
  State<TaxCheckPage> createState() => _TaxCheckPageState();
}

class _TaxCheckPageState extends State<TaxCheckPage> {
  final TextEditingController _nopController = TextEditingController();
  bool _isLoading = false;
  Map<String, dynamic>? _taxData;

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd-MM-yyyy').format(date);
    } catch (e) {
      return dateStr;
    }
  }

  Future<void> _checkTax() async {
    if (_nopController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan masukkan NOP')),
      );
      return;
    }
    
    setState(() {
      _isLoading = true;
      _taxData = null;
    });
    
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://simpari.bondowosokab.go.id/api/get-tagihan'),
      );
      
      request.fields['nop'] = _nopController.text;

      final streamedResponse = await request.send().timeout(const Duration(seconds: 15));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['meta']['status'] == 'success') {
          setState(() {
            _taxData = result['data'];
          });
        } else {
          _showError(result['meta']['message'] ?? 'Data tidak ditemukan');
        }
      } else {
        _showError('Gagal menghubungi server (${response.statusCode})');
      }
    } catch (e) {
      _showError('Kesalahan: ${e.toString()}');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Gagal'),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Cek Pajak Umum'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
            icon: const Icon(Icons.login, color: Colors.white, size: 18),
            label: const Text('Login Petugas', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (_taxData == null) ...[
              const SizedBox(height: 20),
              Image.asset('assets/images/ilustrasi2.png', height: 160),
              const SizedBox(height: 32),
              const Text(
                'Cek Status Tagihan PBB',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              const Text(
                'Masukkan Nomor Objek Pajak (NOP) Anda untuk melihat detail tagihan.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.neutral),
              ),
            ],
            const SizedBox(height: 32),
            TextField(
              controller: _nopController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Nomor Objek Pajak (NOP)',
                hintText: 'Contoh NOP tanpa titik',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey.shade50,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _checkTax,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Cek Sekarang', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
            
            if (_taxData != null) _buildResultCard(),

            const SizedBox(height: 40),
            const Divider(),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Anda petugas pemungut? '),
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const LoginPage()),
                    );
                  },
                  child: const Text(
                    'Login di sini',
                    style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    final status = _taxData!['status'].toString().toUpperCase();
    final isLunas = status == 'LUNAS';

    return Container(
      margin: const EdgeInsets.only(top: 32),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('DETAIL TAGIHAN', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: isLunas ? Colors.green.shade50 : Colors.red.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: isLunas ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text('Nomor Objek Pajak (NOP)', style: TextStyle(color: AppColors.neutral, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            _taxData!['nop'],
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 0.5),
          ),
          const Divider(height: 24),
          _buildInfoRow('Nama WP', _taxData!['masyarakat']['nama']),
          _buildInfoRow('Total Tagihan', 'Rp ${CurrencyUtil.format(_taxData!['jumlah'])}'),
          if (!isLunas) _buildInfoRow('Sisa Tagihan', 'Rp ${CurrencyUtil.format(_taxData!['sisa_tagihan'])}'),
          if (isLunas) _buildInfoRow('Tanggal Lunas', _formatDate(_taxData!['tanggal_lunas'])),
          const SizedBox(height: 16),
          if (!isLunas)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.secondary, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Silakan lakukan pembayaran melalui petugas pemungut desa.',
                      style: TextStyle(color: AppColors.secondary, fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(color: AppColors.neutral, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
