import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class GuestModePage extends StatelessWidget {
  const GuestModePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cek Pajak'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan Nomor Objek Pajak (NOP) Anda untuk melihat status pembayaran.',
              style: TextStyle(fontSize: 16, color: AppColors.neutral),
            ),
            const SizedBox(height: 24),
            TextField(
              decoration: InputDecoration(
                hintText: 'Contoh: 30.77.640.228.054-0380.9',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search, color: AppColors.primary),
                  onPressed: () {},
                ),
              ),
            ),
            const SizedBox(height: 32),
            _buildResultCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Informasi Pajak (NOP: 30.77.640...)', style: TextStyle(fontSize: 12, color: AppColors.neutral)),
                    SizedBox(height: 4),
                    Text(
                      'Bapak Budi Santoso',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle, color: AppColors.success, size: 16),
                    SizedBox(width: 4),
                    Text('LUNAS', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 32),
          _buildInfoRow('Tahun Pajak:', '2023'),
          _buildInfoRow('Tagihan Pokok:', 'Rp 350.000'),
          _buildInfoRow('Denda:', 'Rp 0'),
          _buildInfoRow('Total Tagihan:', 'Rp 350.000', isBold: true),
          _buildInfoRow('Batas Waktu:', '31 Des 2023'),
          const Divider(height: 32),
          const Text('Riwayat Pembayaran Terakhir', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          _buildHistoryItem('25 Mei 2023', 'Rp 350.000 (Lunas)'),
          _buildHistoryItem('10 Jan 2022', 'Rp 330.000 (Lunas)'),
          const SizedBox(height: 16),
          const Text(
            'Keterangan: Data diperbarui secara real-time. Untuk informasi lebih lanjut, hubungi kantor pelayanan pajak terdekat.',
            style: TextStyle(fontSize: 11, color: AppColors.neutral, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.neutral)),
          Text(value, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(String date, String amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(date, style: const TextStyle(fontSize: 13)),
          Text(amount, style: const TextStyle(fontSize: 13, color: AppColors.success)),
        ],
      ),
    );
  }
}
