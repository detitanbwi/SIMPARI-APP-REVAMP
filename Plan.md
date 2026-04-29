# SIMPARI Flutter Remake (V2) Implementation Plan

This document outlines the step-by-step implementation plan for the SIMPARI Flutter Remake (V2) application, focusing on an Offline-First (Hybrid) architecture, API integration, and UI requirements.

## 1. Project Setup & Architecture

* **Architecture**: Clean Architecture or Folder-by-Feature pattern.
* **Layer Separation**: Strictly separate the Data Source layer (API/SQLite) from the UI Layer.
* **Operating Modes (Hybrid Strategy)**:
  * **Offline Mode**: The primary mode for authenticated officers. Allows viewing downloaded tax bills and entering payment transactions (`payment_logs`) completely offline.
  * **Online Mode**: Internet connection is strictly required for:
    * Login & Logout
    * Data Synchronization (Uploading payments & Downloading latest tax bills)
    * "Cek Data Pajak" (Guest Mode / No Login required)
* **Theme & Styling**:
  * Primary Color: `#002B93`
  * Secondary Color: `#CC5900`
  * Font Family: `Inter`
* **Dependencies**:
  * `sqflite` (for SQLite database)
  * `path_provider` (for local file paths)
  * `http` or `dio` (for API requests)
  * `percent_indicator` or `lottie` (for smooth synchronization progress animations)

## 2. Database Foundation (SQLite Schema)

Implement a `DatabaseHelper` class using the Repository Pattern to handle all local database operations for the Offline-First features.

### A. Tables to Create

1. **`tax_objects`** (Master Data Tagihan)
   * `id`: INTEGER (Primary Key)
   * `nop`: TEXT (Unique - Nomor Objek Pajak) - **Must be Indexed for fast search**
   * `nama_wajib_pajak`: TEXT - **Must be Indexed**
   * `alamat_objek`: TEXT
   * `kecamatan`: TEXT
   * `kelurahan`: TEXT
   * `tahun_pajak`: TEXT
   * `tagihan_pokok`: REAL
   * `denda`: REAL
   * `total_tagihan`: REAL (Pokok + Denda)
   * `status_pembayaran`: TEXT ('LUNAS', 'BELUM LUNAS', 'SEBAGIAN')
   * `sisa_tagihan`: REAL
2. **`payment_logs`** (Queue Sinkronisasi)
   * `id`: INTEGER (Primary Key AUTOINCREMENT)
   * `nop`: TEXT (Foreign Key ke `tax_objects`)
   * `nominal_bayar`: REAL
   * `jenis_pembayaran`: TEXT ('PENUH' atau 'SEBAGIAN')
   * `tanggal_bayar`: TEXT (ISO8601 string)
   * `petugas_nik`: TEXT
   * `sync_status`: INTEGER (0 untuk Pending, 1 untuk Terkirim)
   * `transaksi_id_server`: TEXT (Nullable)
3. **`user_session`** (Autentikasi Lokal)
   * `nik`: TEXT (Primary Key)
   * `nama_petugas`: TEXT
   * `token`: TEXT
   * `last_login`: TEXT
   * `is_remembered`: INTEGER (Boolean 0/1)

### B. Logic Requirements for Schema

* **Reactive Update**: Create logic at the repository level so that any new entry in `payment_logs` deducts the `sisa_tagihan` in `tax_objects` and updates `status_pembayaran` if the balance reaches 0.
* **Clean Up**: Setelah proses sinkronisasi (Upload) sukses 100%, data di payment_logs dengan sync_status = 1 boleh dihapus atau tetap disimpan sebagai riwayat lokal (opsional).
* **Currency Handling**: Store monetary values as `REAL` or `INTEGER` (cents) but format as Rupiah (Rp) in the UI.

## 3. API Integration & Dummy Data Strategy

* **Base URL**: `https://simpari.bondowosokab.go.id/api`
* **Authentication Endpoint**: `POST /login`
  * Payload: `content-type: application/x-www-form-urlencoded`
  * Fields: `nik`, `password`
* **Guest Mode Endpoint**: TBD (Endpoint for "Cek Data Pajak" without authentication).
* **Data Strategy**: Use Dummy/Fake Data for API responses during initial development. Build flexible data models so that updating field names later when the real API documentation is provided requires minimal effort.

## 4. UI & Logic Implementation

### A. Login & Guest Page

* **Login Flow**: Requires internet. Ensure `NIK` and `Password` inputs are not empty.
* **UX**: Trigger `HideKeyboard` automatically after the login button is pressed.
* **Guest Mode (Cek Data Pajak)**: Provide a button on the Login screen to access "Cek Data Pajak" as a guest. This feature bypasses SQLite, operates **Online Only**, and queries the server directly using an NOP to view current tax details.

### B. Dashboard Page (Offline First)

* **Achievement UI**: Display real-time progress of bill collection.
  * Calculation: Compare the total bills in SQLite vs. the amount already paid (logged locally).
* **Search**: Implement fast search by `NOP` (leveraging SQLite indexes). Works completely offline.

### C. Detail & Payment Page (Offline Entry)

* **Payment Options**: Provide a clear toggle between "Bayar Penuh" (Full Payment) and "Bayar Sebagian" (Partial Payment).
* **Validation Logic**: Ensure the entered nominal amount never exceeds the `sisa_tagihan`.
* **Action**: Save the transaction directly to local `payment_logs` (queue) with status "Pending" (`sync_status = 0`).

## 5. Advanced Synchronization Logic (Refresh Button)

Implement the `startSync()` function triggered by a Refresh button on the Dashboard. This process requires internet and must be **Atomic**.

* **Trigger UI**: Show a Modal Popup with a `LinearProgressBar` (use `percent_indicator` or `lottie` for polish).
* **Step 1 (Upload)**:
  * Fetch all records from `payment_logs` where `sync_status = 0`.
  * Send data to the server via API.
  * On success, update `sync_status = 1` or delete the records (Clean Up).
* **Step 2 (Download)**:
  * Fetch the latest bill data from the server.
  * Update the local SQLite `tax_objects` database.
* **Finalize**: Close the modal and show a "Sinkronisasi Berhasil" notification.
