import 'package:flutter/material.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:simpari_revamp/core/api/sync_service.dart';
import 'package:simpari_revamp/core/database/database_helper.dart';
import 'package:simpari_revamp/core/theme/app_colors.dart';
import 'package:simpari_revamp/features/tax_object/presentation/pages/detail_tagihan_page.dart';
import 'package:simpari_revamp/features/auth/presentation/pages/login_page.dart';
import 'package:simpari_revamp/core/utils/currency_util.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _currentIndex = 0;
  bool _isLoading = true;
  Map<String, dynamic>? _pemungutData;
  List<Map<String, dynamic>> _taxObjects = [];
  List<Map<String, dynamic>> _filteredTaxObjects = [];
  final _searchController = TextEditingController();
  final _syncService = SyncService();
  
  String _sortBy = 'nama'; // 'nama', 'status', 'nop'
  bool _isAscending = true;

  @override
  void initState() {
    super.initState();
    _startInitialSync();
  }

  Future<void> _startInitialSync() async {
    // 1. Load local data immediately (No more full white screen)
    await _loadLocalData();

    final session = await DatabaseHelper.instance.getSession();
    if (session == null) {
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => LoginPage()),
          (route) => false,
        );
      }
      return;
    }

    final List<ConnectivityResult> connectivityResult = await (Connectivity().checkConnectivity());
    
    // Check if there is no connection at all
    if (connectivityResult.contains(ConnectivityResult.none)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak ada koneksi internet. Bekerja offline.')),
        );
      }
      return;
    }

    // Attempt synchronization
    await _performActualSync(session['token']);
  }

  Future<void> _performActualSync(String token) async {
    if (!mounted) return;

    // Show aesthetic loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 50,
                height: 50,
                child: CircularProgressIndicator(
                  strokeWidth: 4,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Sinkronisasi Data',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Sedang menyelaraskan data dengan server. Mohon tunggu...',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.neutral, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );

    final result = await _syncService.performSync(token);
    
    if (mounted) {
      Navigator.pop(context); // Close loading dialog
      
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.green,
          ),
        );

        // Save server target for local calculations
        final p = result['pemungut'];
        final double normalizedPercentage = (p['persentase'] as num).toDouble() / 100;
        p['persentase'] = normalizedPercentage;

        await DatabaseHelper.instance.updateSessionAchievement(
          (p['target_nominal'] as num).toDouble(),
          (p['target_tercapai'] as num).toDouble(),
        );

        setState(() {
          _pemungutData = p;
        });
        await _loadLocalData();
      } else {
        // Show error dialog with retry option
        _showSyncErrorDialog(result['message'], token);
      }
    }
  }

  void _showSyncErrorDialog(String message, String token) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.sync_problem, color: Colors.orange[800]),
            const SizedBox(width: 10),
            const Text('Gagal Sinkronisasi'),
          ],
        ),
        content: Text(
          message.contains('SocketException') || message.contains('TimeoutException')
              ? 'Koneksi internet lambat atau bermasalah. Silakan coba lagi atau gunakan mode offline.'
              : message,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('Mode Offline', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _performActualSync(token);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }

  Future<void> _loadLocalData() async {
    final taxData = await DatabaseHelper.instance.getAllTaxObjects();
    final achievementData = await DatabaseHelper.instance.getAchievementSummary();
    
    setState(() {
      _taxObjects = taxData;
      _applySortAndFilter();
      // Always update Achievement with local calculation for instant feedback
      _pemungutData = achievementData; 
      _isLoading = false;
    });
  }

  void _onSearchChanged(String query) {
    _applySortAndFilter();
  }

  void _updateSort(String value) {
    setState(() {
      if (_sortBy == value) {
        _isAscending = !_isAscending;
      } else {
        _sortBy = value;
        _isAscending = true;
      }
    });
    _applySortAndFilter();
  }

  void _applySortAndFilter() {
    List<Map<String, dynamic>> results = _taxObjects.where((item) {
      final query = _searchController.text.toLowerCase();
      final nop = (item['nop'] ?? '').toLowerCase();
      final nama = (item['nama_wajib_pajak'] ?? '').toLowerCase();
      return nop.contains(query) || nama.contains(query);
    }).toList();

    results.sort((a, b) {
      int comparison = 0;
      if (_sortBy == 'nama') {
        comparison = (a['nama_wajib_pajak'] ?? '').compareTo(b['nama_wajib_pajak'] ?? '');
      } else if (_sortBy == 'status') {
        comparison = (a['status_pembayaran'] ?? '').compareTo(b['status_pembayaran'] ?? '');
      } else if (_sortBy == 'nop') {
        comparison = (a['nop'] ?? '').compareTo(b['nop'] ?? '');
      }
      return _isAscending ? comparison : -comparison;
    });

    setState(() {
      _filteredTaxObjects = results;
    });
  }

  PopupMenuItem<String> _buildSortItem(String value, String label, IconData icon) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: _sortBy == value ? AppColors.primary : Colors.grey),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: _sortBy == value ? AppColors.primary : Colors.black)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'SIMPARI',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            fontSize: 22,
          ),
        ),
        actions: [
          _buildActionButton(Icons.logout, 'Keluar', () async {
            await DatabaseHelper.instance.clearSession();
            if (mounted) {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => LoginPage()),
                (route) => false,
              );
            }
          }),
          _buildActionButton(Icons.sync, 'Sync', _startInitialSync),
        ],
      ),
      body: _isLoading && _taxObjects.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _currentIndex == 0
              ? _buildHomeBody()
              : _buildProfileBody(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: AppColors.primary,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20),
            Text(label, style: const TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeBody() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredTaxObjects.length + 3, // +3 for AchievementCard, Spacer, SearchBar, and spacing
      itemBuilder: (context, index) {
        if (index == 0) return _buildAchievementCard();
        if (index == 1) return const SizedBox(height: 24);
        if (index == 2) {
          return Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        decoration: const InputDecoration(
                          hintText: 'Cari NOP atau Nama...',
                          border: InputBorder.none,
                          prefixIcon: Icon(Icons.search, color: Colors.grey),
                          contentPadding: EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        _isAscending ? Icons.arrow_upward : Icons.arrow_downward,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      onPressed: () => _updateSort(_sortBy),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.filter_list, color: AppColors.primary),
                      onSelected: _updateSort,
                      itemBuilder: (context) => [
                        _buildSortItem('nama', 'Nama', Icons.person),
                        _buildSortItem('status', 'Status', Icons.info_outline),
                        _buildSortItem('nop', 'NOP', Icons.numbers),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          );
        }

        final item = _filteredTaxObjects[index - 3];
        return _buildTaxObjectItem(item);
      },
    );
  }

  Widget _buildTaxObjectItem(Map<String, dynamic> item) {
    bool isLunas = item['status_pembayaran'] == 'LUNAS';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Text(item['nama_wajib_pajak'] ?? 'Tanpa Nama', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('NOP ${item['nop']}', style: const TextStyle(fontSize: 12)),
        trailing: ElevatedButton(
          onPressed: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => DetailTagihanPage(taxObject: item),
              ),
            );
            
            if (result == true) {
              await _loadLocalData();
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: isLunas ? AppColors.success : AppColors.primary,
            minimumSize: const Size(60, 32),
            padding: const EdgeInsets.symmetric(horizontal: 16),
          ),
          child: Text(isLunas ? 'Lunas' : 'Cek', style: const TextStyle(fontSize: 12)),
        ),
      ),
    );
  }

  // Remove the old _buildTaxObjectList method as it's now integrated into the builder

  Widget _buildAchievementCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Achievement',
                style: TextStyle(color: AppColors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                '${((_pemungutData?['persentase'] ?? 0.0) * 100).toStringAsFixed(1)}%',
                style: const TextStyle(color: AppColors.secondary, fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LinearPercentIndicator(
            lineHeight: 12.0,
            percent: (_pemungutData?['persentase'] ?? 0.0).toDouble().clamp(0.0, 1.0),
            backgroundColor: Colors.white24,
            progressColor: AppColors.secondary,
            barRadius: const Radius.circular(10),
            padding: EdgeInsets.zero,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rp ${CurrencyUtil.format(_pemungutData?['target_tercapai'])} / Rp ${CurrencyUtil.format(_pemungutData?['target_nominal'])}',
                    style: const TextStyle(color: AppColors.white, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sisa Rp ${CurrencyUtil.format(_pemungutData?['sisa_tagihan'])}',
                    style: const TextStyle(color: AppColors.secondary, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
                child: const Icon(Icons.trending_up, color: AppColors.white, size: 20),
              )
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 50,
            backgroundColor: AppColors.primary,
            child: Icon(Icons.person, size: 50, color: AppColors.white),
          ),
          const SizedBox(height: 16),
          const Text('Budi Santoso', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const Text('NIP: 19801234 200501 1 001', style: TextStyle(color: AppColors.neutral)),
          const SizedBox(height: 32),
          _buildKinerjaCard(),
        ],
      ),
    );
  }

  Widget _buildKinerjaCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Kinerja Bulan Ini', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          _buildKinerjaRow(Icons.account_balance_wallet, 'TOTAL TERKUMPUL', 'Rp 125.500.000'),
          const Divider(height: 32),
          _buildKinerjaRow(Icons.track_changes, 'TARGET', 'Rp 150.000.000'),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text('85%', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.secondary)),
            ],
          ),
          LinearPercentIndicator(
            lineHeight: 8.0,
            percent: 0.85,
            backgroundColor: Colors.black.withOpacity(0.05),
            progressColor: AppColors.secondary,
            barRadius: const Radius.circular(10),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Widget _buildKinerjaRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 24),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10, color: AppColors.neutral, letterSpacing: 1.1)),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary)),
          ],
        )
      ],
    );
  }

}
