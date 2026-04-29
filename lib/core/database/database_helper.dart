import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('simpari.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE tax_objects ADD COLUMN is_dirty INTEGER DEFAULT 0');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE user_session ADD COLUMN target_nominal REAL DEFAULT 0');
      await db.execute('ALTER TABLE user_session ADD COLUMN target_tercapai_server REAL DEFAULT 0');
    }
  }

  Future _createDB(Database db, int version) async {
    const textType = 'TEXT NOT NULL';
    const realType = 'REAL NOT NULL';
    const integerType = 'INTEGER NOT NULL';
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';

    // User Session Table
    await db.execute('''
      CREATE TABLE user_session (
        nik $textType PRIMARY KEY,
        nama_petugas $textType,
        token $textType,
        last_login $textType,
        is_remembered INTEGER NOT NULL,
        target_nominal REAL DEFAULT 0,
        target_tercapai_server REAL DEFAULT 0
      )
    ''');

    // Tax Objects Table
    await db.execute('''
      CREATE TABLE tax_objects (
        id INTEGER PRIMARY KEY,
        nop TEXT NOT NULL UNIQUE,
        nama_wajib_pajak $textType,
        alamat_objek $textType,
        kecamatan $textType,
        kelurahan $textType,
        tahun_pajak $textType,
        tagihan_pokok $realType,
        denda $realType,
        total_tagihan $realType,
        status_pembayaran $textType,
        sisa_tagihan $realType,
        is_dirty INTEGER DEFAULT 0
      )
    ''');

    // Payment Logs (Queue) Table
    await db.execute('''
      CREATE TABLE payment_logs (
        id $idType,
        nop $textType,
        nominal_bayar $realType,
        jenis_pembayaran $textType,
        tanggal_bayar $textType,
        petugas_nik $textType,
        sync_status $integerType,
        transaksi_id_server TEXT,
        FOREIGN KEY (nop) REFERENCES tax_objects (nop)
      )
    ''');

    // Create Indexes for performance
    await db.execute('CREATE INDEX idx_tax_nop ON tax_objects (nop)');
    await db.execute('CREATE INDEX idx_tax_nama ON tax_objects (nama_wajib_pajak)');
  }

  // --- Helper Methods ---

  Future<void> saveSession(Map<String, dynamic> session) async {
    final db = await database;
    await db.delete('user_session'); // Clear any old sessions first
    await db.insert(
      'user_session',
      session,
    );
  }

  Future<Map<String, dynamic>?> getSession() async {
    final db = await database;
    final results = await db.query('user_session', limit: 1);
    if (results.isNotEmpty) return results.first;
    return null;
  }

  Future<void> updateSessionAchievement(double target, double tercapai) async {
    final db = await database;
    await db.update('user_session', {
      'target_nominal': target,
      'target_tercapai_server': tercapai,
    });
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.delete('user_session');
  }

  Future<void> savePayment(Map<String, dynamic> payment) async {
    final db = await database;
    
    await db.transaction((txn) async {
      // 1. Insert into payment_logs
      await txn.insert('payment_logs', payment);

      // 2. Update tax_objects (Reactive logic)
      final nop = payment['nop'];
      final amountPaid = payment['nominal_bayar'];

      final List<Map<String, dynamic>> results = await txn.query(
        'tax_objects',
        where: 'nop = ?',
        whereArgs: [nop],
      );

      if (results.isNotEmpty) {
        final currentSisa = results.first['sisa_tagihan'] as double;
        final newSisa = currentSisa - amountPaid;
        final newStatus = newSisa <= 0 ? 'LUNAS' : 'SEBAGIAN';

        await txn.update(
          'tax_objects',
          {
            'sisa_tagihan': newSisa < 0 ? 0 : newSisa,
            'status_pembayaran': newStatus,
            'is_dirty': 1,
          },
          where: 'nop = ?',
          whereArgs: [nop],
        );
      }
    });
  }

  Future<List<Map<String, dynamic>>> getUnsyncedPaymentsGroupedByNop() async {
    final db = await database;
    // Aggregate payments per NOP
    final results = await db.rawQuery('''
      SELECT nop, SUM(nominal_bayar) as total_bayar 
      FROM payment_logs 
      WHERE sync_status = 0 
      GROUP BY nop
    ''');
    return results;
  }

  Future<void> markPaymentsAsSynced(List<String> nops) async {
    final db = await database;
    await db.update(
      'payment_logs',
      {'sync_status': 1},
      where: 'nop IN (${nops.map((e) => "'$e'").join(',')}) AND sync_status = 0',
    );
    // Also reset is_dirty in tax_objects
    await db.update(
      'tax_objects',
      {'is_dirty': 0},
      where: 'nop IN (${nops.map((e) => "'$e'").join(',')})',
    );
  }

  Future<List<Map<String, dynamic>>> getDirtyTaxObjects() async {
    final db = await database;
    return await db.query('tax_objects', where: 'is_dirty = ?', whereArgs: [1]);
  }

  Future<void> syncTaxObjects(List<dynamic> masyarakat) async {
    final db = await database;
    await db.transaction((txn) async {
      for (var item in masyarakat) {
        await txn.insert(
          'tax_objects',
          {
            'nop': item['nop'],
            'nama_wajib_pajak': item['nama'],
            'alamat_objek': item['alamat'],
            'kecamatan': '', // Need to handle if not in API
            'kelurahan': '', 
            'tahun_pajak': item['tanggal_tagihan'].split('-')[0],
            'tagihan_pokok': item['jumlah'],
            'denda': 0.0,
            'total_tagihan': item['jumlah'],
            'status_pembayaran': item['status_lunas'] == 1 ? 'LUNAS' : 'BELUM LUNAS',
            'sisa_tagihan': item['sisa_tagihan'],
            'is_dirty': 0, // Reset dirty status as it's from server
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<Map<String, dynamic>> getAchievementSummary() async {
    final db = await database;
    
    // 1. Get the stored target from server
    final session = await getSession();
    double target = (session?['target_nominal'] as num?)?.toDouble() ?? 0.0;
    double serverCollected = (session?['target_tercapai_server'] as num?)?.toDouble() ?? 0.0;
    
    // 2. Sum local payments
    final localUnsyncedResult = await db.rawQuery('SELECT SUM(nominal_bayar) as collected FROM payment_logs WHERE sync_status = 0');
    double localUnsynced = (localUnsyncedResult.first['collected'] as num?)?.toDouble() ?? 0.0;

    final allLocalPaidResult = await db.rawQuery('SELECT SUM(nominal_bayar) as collected FROM payment_logs');
    double allLocalPaid = (allLocalPaidResult.first['collected'] as num?)?.toDouble() ?? 0.0;

    // 3. Fallback target: If server target is missing, use local NOPs sum + paid amount
    if (target <= 0) {
      final totalResult = await db.rawQuery('SELECT SUM(total_tagihan) as total FROM tax_objects');
      double totalLocalSisa = (totalResult.first['total'] as num?)?.toDouble() ?? 0.0;
      target = totalLocalSisa + allLocalPaid;
    }

    // 4. Total Collected: Server Baseline + Unsynced Local
    // If we never synced (serverCollected is 0), totalCollected will just be allLocalPaid
    double totalCollected = serverCollected + localUnsynced;
    if (serverCollected == 0) {
      totalCollected = allLocalPaid;
    }
    
    double percentage = target > 0 ? (totalCollected / target) : 0.0;
    if (percentage > 1.0) percentage = 1.0;
    
    double sisa = target - totalCollected;

    return {
      'target_nominal': target,
      'target_tercapai': totalCollected,
      'sisa_tagihan': sisa < 0 ? 0 : sisa,
      'persentase': percentage,
    };
  }

  Future<List<Map<String, dynamic>>> getAllTaxObjects() async {
    final db = await database;
    return await db.query('tax_objects');
  }

  Future<void> close() async {
    final db = await database;
    db.close();
  }
}
