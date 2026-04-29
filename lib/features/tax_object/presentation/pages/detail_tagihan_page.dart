import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_util.dart';
import '../../../../core/database/database_helper.dart';

class DetailTagihanPage extends StatefulWidget {
  final Map<String, dynamic> taxObject;
  const DetailTagihanPage({super.key, required this.taxObject});

  @override
  State<DetailTagihanPage> createState() => _DetailTagihanPageState();
}

class _DetailTagihanPageState extends State<DetailTagihanPage> {
  bool _isFullPayment = true;
  late final TextEditingController _amountController;
  late final bool _isAlreadyLunas;

  @override
  void initState() {
    super.initState();
    _isAlreadyLunas = widget.taxObject['status_pembayaran'] == 'LUNAS';
    _amountController = TextEditingController(text: CurrencyUtil.format(widget.taxObject['sisa_tagihan']));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Tagihan & Bayar'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildDetailCard(),
            if (!_isAlreadyLunas) ...[
              const SizedBox(height: 24),
              _buildPaymentSelection(),
              const SizedBox(height: 24),
              _buildAmountInput(),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: _handlePayment,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: const Text('Bayar Sekarang', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ] else ...[
              const SizedBox(height: 40),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.success),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, color: AppColors.success),
                    SizedBox(width: 8),
                    Text(
                      'Tagihan ini sudah Lunas',
                      style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDetailCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDetailItem('Nama Wajib Pajak', widget.taxObject['nama_wajib_pajak'] ?? '-'),
          const Divider(height: 24),
          _buildDetailItem('Alamat Objek Pajak', widget.taxObject['alamat'] ?? '-'),
          const Divider(height: 24),
          _buildDetailItem('NOP', widget.taxObject['nop'] ?? '-'),
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Sisa Tagihan', style: TextStyle(color: AppColors.neutral, fontSize: 14)),
              Text(
                'Rp ${CurrencyUtil.format(widget.taxObject['sisa_tagihan'])}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.neutral, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildPaymentSelection() {
    return Row(
      children: [
        Expanded(
          child: _buildToggleItem(
            'Bayar Penuh',
            _isFullPayment,
            () => setState(() {
              _isFullPayment = true;
              _amountController.text = CurrencyUtil.format(widget.taxObject['sisa_tagihan']);
            }),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildToggleItem(
            'Bayar Sebagian',
            !_isFullPayment,
            () => setState(() {
              _isFullPayment = false;
              _amountController.text = ''; // Clear for user input
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildToggleItem(String label, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? AppColors.secondary : AppColors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isActive ? AppColors.secondary : Colors.black12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? AppColors.white : AppColors.neutral,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildAmountInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Masukkan jumlah pembayaran', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        TextField(
          controller: _amountController,
          enabled: !_isFullPayment,
          keyboardType: TextInputType.number,
          inputFormatters: [CurrencyInputFormatter()],
          decoration: InputDecoration(
            hintText: 'Contoh: 500.000',
            prefixText: 'Rp ',
            filled: true,
            fillColor: _isFullPayment ? Colors.black.withValues(alpha: 0.05) : AppColors.white,
          ),
        ),
      ],
    );
  }

  Future<void> _handlePayment() async {
    final double amount = CurrencyUtil.parse(_amountController.text);
    
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan jumlah pembayaran yang valid')),
      );
      return;
    }

    final session = await DatabaseHelper.instance.getSession();
    
    await DatabaseHelper.instance.savePayment({
      'nop': widget.taxObject['nop'],
      'nominal_bayar': amount,
      'jenis_pembayaran': _isFullPayment ? 'Penuh' : 'Sebagian',
      'tanggal_bayar': DateTime.now().toIso8601String(),
      'petugas_nik': session?['nik'] ?? '0',
      'sync_status': 0, // 0 = Pending sync
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pembayaran berhasil disimpan (Offline)')),
      );
      Navigator.pop(context, true); // Return true to trigger refresh
    }
  }
}
