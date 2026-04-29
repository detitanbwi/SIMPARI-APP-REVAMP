import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:simpari_revamp/core/database/database_helper.dart';

class SyncService {
  static const String baseUrl = 'https://simpari.bondowosokab.go.id/api';

  Future<Map<String, dynamic>> performSync(String token) async {
    try {
      final db = DatabaseHelper.instance;

      // Step 1: Upload aggregated payments
      final unsynced = await db.getUnsyncedPaymentsGroupedByNop();
      
      if (unsynced.isNotEmpty) {
        final List<Map<String, dynamic>> riwayat = unsynced.map((item) {
          return {
            'nop': item['nop'],
            'bayar': item['total_bayar'],
            'gambar': '', // Placeholder as per API spec
          };
        }).toList();

        final request = http.MultipartRequest(
          'POST',
          Uri.parse('$baseUrl/tagihan/bayar-tagihan'),
        );
        
        request.headers.addAll({
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        });
        
        request.fields['riwayat_tagihan'] = json.encode(riwayat);

        final streamedResponse = await request.send().timeout(const Duration(seconds: 20));
        final uploadResponse = await http.Response.fromStream(streamedResponse);

        if (uploadResponse.statusCode == 200) {
          final uploadResult = jsonDecode(uploadResponse.body);
          final meta = uploadResult['meta'];
          if (meta != null && meta['status'] == 'success') {
            // Mark as synced locally
            final nops = unsynced.map((e) => e['nop'] as String).toList();
            await db.markPaymentsAsSynced(nops);
          } else {
             return {
              'success': false,
              'message': 'Gagal Upload: ${meta != null ? meta['message'] : uploadResponse.body}',
            };
          }
        } else {
           return {
            'success': false,
            'message': 'Gagal Upload (Server: ${uploadResponse.statusCode}) - ${uploadResponse.body}',
          };
        }
      }

      // Step 2: Download latest profile and tax objects
      final response = await http.get(
        Uri.parse('$baseUrl/profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          // Update SQLite with the new data
          await db.syncTaxObjects(data['masyarakat']);
          return {
            'success': true,
            'message': 'Sinkronisasi Berhasil',
            'pemungut': data['pemungut'],
          };
        }
      }

      return {
        'success': false,
        'message': 'Gagal mengambil data profil: ${response.statusCode}',
      };
    } catch (e) {
      return {
        'success': false,
        'isTimeout': e is TimeoutException,
        'message': 'Kesalahan Sinkronisasi: ${e.toString()}',
      };
    }
  }
}
