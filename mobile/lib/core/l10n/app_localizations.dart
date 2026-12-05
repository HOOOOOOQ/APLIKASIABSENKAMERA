import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Terjemahan aplikasi (Bahasa Indonesia default, Inggris opsional).
///
/// Dibuat manual (tanpa gen-l10n) supaya tidak bergantung pada lokasi file
/// hasil generator antar versi Flutter. String bawaan Flutter (tanggal, tombol
/// dialog) tetap ditangani oleh `flutter_localizations`.
class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  bool get _id => locale.languageCode != 'en';

  static const List<Locale> supportedLocales = [Locale('id'), Locale('en')];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) =>
      Localizations.of<AppLocalizations>(context, AppLocalizations)!;

  // ------------------------------------------------------------------ Umum
  String get appName => 'SmartAbsen';
  String get tagline =>
      _id ? 'Absensi digital sekolah yang seru!' : 'Fun digital school attendance!';
  String get ok => _id ? 'Oke' : 'OK';
  String get cancel => _id ? 'Batal' : 'Cancel';
  String get save => _id ? 'Simpan' : 'Save';
  String get next => _id ? 'Lanjut' : 'Next';
  String get back => _id ? 'Kembali' : 'Back';
  String get skip => _id ? 'Lewati' : 'Skip';
  String get start => _id ? 'Mulai Sekarang' : 'Get Started';
  String get loading => _id ? 'Memuat...' : 'Loading...';
  String get retry => _id ? 'Coba Lagi' : 'Retry';
  String get justNow => _id ? 'Baru saja' : 'Just now';
  String get close => _id ? 'Tutup' : 'Close';
  String get or => _id ? 'atau' : 'or';

  // ------------------------------------------------------------- Onboarding
  String get onboardingTitle1 => _id ? 'Absen Pakai Wajah!' : 'Face Attendance!';
  String get onboardingDesc1 => _id
      ? 'Cukup tatap kamera, SmartAbsen mengenali wajahmu dalam hitungan detik. Anti-foto, anti-curang.'
      : 'Just look at the camera and SmartAbsen recognizes your face in seconds. Photo-proof, cheat-proof.';
  String get onboardingTitle2 => _id ? 'Chat Seru & Realtime' : 'Fun Realtime Chat';
  String get onboardingDesc2 => _id
      ? 'Ngobrol bareng teman sekelas, guru, dan grup mapel. Pesan sudah dibaca? Centangnya berubah biru!'
      : 'Chat with classmates, teachers, and subject groups. Message read? The ticks turn blue!';
  String get onboardingTitle3 =>
      _id ? 'Pantau Kehadiranmu' : 'Track Your Attendance';
  String get onboardingDesc3 => _id
      ? 'Lihat riwayat, kalender kehadiran, streak, dan kumpulkan badge manga setiap hari.'
      : 'See history, attendance calendar, streaks, and collect manga badges every day.';

  // ------------------------------------------------------------------ Auth
  String get login => _id ? 'Masuk' : 'Sign In';
  String get loginTitle => _id ? 'Selamat datang kembali!' : 'Welcome back!';
  String get loginSubtitle => _id
      ? 'Masuk untuk mulai absen hari ini.'
      : "Sign in to start today's attendance.";
  String get email => 'Email';
  String get emailHint => _id ? 'nama@sekolah.sch.id' : 'name@school.sch.id';
  String get password => _id ? 'Kata sandi' : 'Password';
  String get passwordHint =>
      _id ? 'Minimal 8 karakter' : 'At least 8 characters';
  String get confirmPassword =>
      _id ? 'Konfirmasi kata sandi' : 'Confirm password';
  String get forgotPassword =>
      _id ? 'Lupa kata sandi?' : 'Forgot password?';
  String get signInWithGoogle =>
      _id ? 'Masuk dengan Google' : 'Continue with Google';
  String get noAccount => _id ? 'Belum punya akun?' : "Don't have an account?";
  String get register => _id ? 'Daftar' : 'Sign Up';
  String get registerTitle => _id ? 'Buat akun baru' : 'Create an account';
  String get registerSubtitle => _id
      ? 'Isi data dasar dulu, nanti dilengkapi bareng wali kelas.'
      : 'Fill in the basics first, complete the rest with your homeroom teacher.';
  String get fullName => _id ? 'Nama lengkap' : 'Full name';
  String get haveAccount =>
      _id ? 'Sudah punya akun?' : 'Already have an account?';
  String get forgotTitle => _id ? 'Lupa kata sandi' : 'Forgot password';
  String get forgotSubtitle => _id
      ? 'Masukkan email akunmu. Kami akan mengirim kode OTP 6 digit.'
      : 'Enter your account email. We will send a 6-digit OTP code.';
  String get sendOtp => _id ? 'Kirim Kode OTP' : 'Send OTP Code';
  String get otpTitle => _id ? 'Verifikasi OTP' : 'Verify OTP';
  String get otpSubtitle => _id
      ? 'Masukkan 6 digit kode yang dikirim ke'
      : 'Enter the 6-digit code sent to';
  String get otpCode => _id ? 'Kode OTP' : 'OTP code';
  String get verify => _id ? 'Verifikasi' : 'Verify';
  String get resendOtp => _id ? 'Kirim ulang kode' : 'Resend code';
  String resendIn(int seconds) =>
      _id ? 'Kirim ulang dalam ${seconds}d' : 'Resend in ${seconds}s';
  String get resetTitle => _id ? 'Kata sandi baru' : 'New password';
  String get resetSubtitle => _id
      ? 'Buat kata sandi baru yang kuat dan mudah diingat.'
      : 'Create a strong and memorable new password.';
  String get newPassword => _id ? 'Kata sandi baru' : 'New password';
  String get resetPassword =>
      _id ? 'Simpan kata sandi baru' : 'Save new password';
  String get logout => _id ? 'Keluar' : 'Sign out';
  String get logoutConfirmTitle =>
      _id ? 'Keluar dari akun?' : 'Sign out?';
  String get logoutConfirmDesc => _id
      ? 'Kamu perlu masuk kembali untuk absen.'
      : 'You will need to sign in again to check in.';

  // --------------------------------------------------------- Account setup
  String get setupTitle => _id ? 'Lengkapi akunmu' : 'Complete your account';
  String get setupSubtitle => _id
      ? 'Pilih peran dan isi data identitas. Admin sekolah akan memverifikasinya.'
      : 'Choose your role and fill in your identity. The school admin will verify it.';
  String get chooseRole => _id ? 'Pilih peran' : 'Choose a role';
  String get roleSiswa => _id ? 'Siswa' : 'Student';
  String get roleSiswaDesc =>
      _id ? 'Absen, lihat riwayat, dan chat.' : 'Check in, view history, and chat.';
  String get roleOrangTua => _id ? 'Orang Tua / Wali' : 'Parent / Guardian';
  String get roleOrangTuaDesc =>
      _id ? 'Pantau kehadiran anak.' : "Monitor your child's attendance.";
  String get roleGuruMapel => _id ? 'Guru Mapel' : 'Subject Teacher';
  String get roleGuruMapelDesc => _id
      ? 'Buka sesi absen dan rekap mapel.'
      : 'Open attendance sessions and subject recap.';
  String get roleWaliKelas => _id ? 'Wali Kelas' : 'Homeroom Teacher';
  String get roleWaliKelasDesc => _id
      ? 'Kelola kelas dan approval izin.'
      : 'Manage class and leave approvals.';
  String get roleGuruBk => _id ? 'Guru BK' : 'Counselor';
  String get roleGuruBkDesc =>
      _id ? 'Pendampingan siswa bermasalah.' : 'Counsel students in need.';
  String get roleStafTu => _id ? 'Staf TU' : 'Administration Staff';
  String get roleStafTuDesc =>
      _id ? 'Kelola data sekolah.' : 'Manage school data.';
  String get roleSuperAdmin => 'Super Admin';
  String get roleKepalaSekolah => _id ? 'Kepala Sekolah' : 'Principal';
  String get roleWakasekKurikulum =>
      _id ? 'Wakil Kepala Sekolah (Kurikulum)' : 'Vice Principal (Curriculum)';
  String get roleWakasekKesiswaan =>
      _id ? 'Wakil Kepala Sekolah (Kesiswaan)' : 'Vice Principal (Student Affairs)';
  String get roleKetuaKelas => _id ? 'Ketua Kelas' : 'Class President';
  String get identityData => _id ? 'Data identitas' : 'Identity data';
  String get nis => 'NIS';
  String get nip => 'NIP';
  String get nisHint => _id ? 'Nomor Induk Siswa' : 'Student identification number';
  String get nipHint =>
      _id ? 'Nomor Induk Pegawai' : 'Employee identification number';
  String get classLabel => _id ? 'Kelas' : 'Class';
  String get chooseClass => _id ? 'Pilih kelas' : 'Select class';
  String get phone => _id ? 'Nomor HP' : 'Phone number';
  String get phoneHint => _id ? '0812xxxxxxxx' : '+62812xxxxxxxx';
  String get childNis => _id ? 'NIS anak' : "Child's student ID";
  String get submitSetup =>
      _id ? 'Kirim & tunggu verifikasi' : 'Submit & wait for verification';
  String get setupSuccess => _id ? 'Data terkirim!' : 'Submitted!';

  // --------------------------------------------------------------- Pending
  String get pendingTitle =>
      _id ? 'Menunggu verifikasi' : 'Awaiting verification';
  String get pendingDesc => _id
      ? 'Data akunmu sedang diperiksa admin sekolah. Kamu akan mendapat notifikasi setelah disetujui.'
      : 'Your account is being reviewed by the school admin. You will be notified once approved.';
  String get rejectedTitle => _id ? 'Akun ditolak' : 'Account rejected';
  String get rejectedDesc => _id
      ? 'Pengajuan akunmu ditolak oleh admin.'
      : 'Your account request was rejected by the admin.';
  String get rejectionReason => _id ? 'Alasan' : 'Reason';
  String get checkStatus => _id ? 'Cek status' : 'Check status';
  String get statusPending => _id ? 'Menunggu' : 'Pending';
  String get statusActive => _id ? 'Aktif' : 'Active';
  String get statusRejected => _id ? 'Ditolak' : 'Rejected';
  String get statusSuspended => _id ? 'Ditangguhkan' : 'Suspended';

  // ------------------------------------------------------------------ Home
  String get greetingMorning => _id ? 'Selamat pagi' : 'Good morning';
  String get greetingAfternoon => _id ? 'Selamat siang' : 'Good afternoon';
  String get greetingEvening => _id ? 'Selamat malam' : 'Good evening';
  String get home => _id ? 'Beranda' : 'Home';
  String get schedule => _id ? 'Jadwal' : 'Schedule';
  String get chat => 'Chat';
  String get profile => _id ? 'Profil' : 'Profile';
  String get todayAttendance => _id ? 'Absensi hari ini' : "Today's attendance";
  String get notCheckedIn => _id ? 'Belum absen' : 'Not checked in';
  String get phase1Title => _id ? 'Fase 1 selesai!' : 'Phase 1 complete!';
  String get phase1Desc => _id
      ? 'Design system, autentikasi, dan onboarding sudah aktif. Fitur absensi wajah menyusul di Fase 3.'
      : 'Design system, authentication, and onboarding are ready. Face attendance arrives in Phase 3.';
  String get scheduleEmptyTitle =>
      _id ? 'Jadwal belum aktif' : 'Schedule not available yet';
  String get scheduleEmptyDesc => _id
      ? 'Jadwal pelajaran harian akan tampil di sini pada Fase 4.'
      : 'The daily class schedule will appear here in Phase 4.';
  String get chatEmptyTitle =>
      _id ? 'Chat belum aktif' : 'Chat not available yet';
  String get chatEmptyDesc => _id
      ? 'Chat realtime dengan centang biru hadir di Fase 5.'
      : 'Realtime chat with blue ticks arrives in Phase 5.';

  // ------------------------------------------------------ Profil & settings
  String get settings => _id ? 'Pengaturan' : 'Settings';
  String get appearance => _id ? 'Tampilan' : 'Appearance';
  String get theme => _id ? 'Tema' : 'Theme';
  String get themeSystem => _id ? 'Sistem' : 'System';
  String get themeLight => _id ? 'Terang' : 'Light';
  String get themeDark => _id ? 'Gelap' : 'Dark';
  String get language => _id ? 'Bahasa' : 'Language';
  String get languageId => 'Indonesia';
  String get languageEn => 'English';
  String get security => _id ? 'Keamanan' : 'Security';
  String get appLock => _id ? 'Kunci aplikasi' : 'App lock';
  String get appLockDesc => _id
      ? 'Buka aplikasi dengan PIN atau biometrik.'
      : 'Unlock the app with a PIN or biometrics.';
  String get appLockOn => _id ? 'Aktif' : 'Enabled';
  String get appLockOff => _id ? 'Nonaktif' : 'Disabled';
  String get useBiometric => _id ? 'Gunakan biometrik' : 'Use biometrics';
  String get biometricUnavailable => _id
      ? 'Biometrik tidak tersedia di perangkat ini'
      : 'Biometrics are not available on this device';
  String get pinSetupTitle => _id ? 'Buat PIN' : 'Create a PIN';
  String get pinSetupDesc => _id
      ? 'Masukkan 6 digit PIN untuk mengunci aplikasi.'
      : 'Enter a 6-digit PIN to lock the app.';
  String get pinConfirm => _id ? 'Konfirmasi PIN' : 'Confirm PIN';
  String get pin => 'PIN';
  String get pinMismatch =>
      _id ? 'Konfirmasi PIN tidak sama' : 'PIN confirmation does not match';
  String get disableLockTitle =>
      _id ? 'Matikan kunci aplikasi?' : 'Disable app lock?';
  String get disableLockDesc => _id
      ? 'Masukkan PIN saat ini untuk mematikan kunci.'
      : 'Enter your current PIN to disable the lock.';
  String get currentPin => _id ? 'PIN saat ini' : 'Current PIN';
  String get sessions => _id ? 'Sesi login' : 'Login sessions';
  String get sessionsDesc => _id
      ? 'Perangkat yang sedang masuk ke akunmu.'
      : 'Devices currently signed in to your account.';
  String get thisDevice => _id ? 'Perangkat ini' : 'This device';
  String get revoke => _id ? 'Cabut' : 'Revoke';
  String get revokeSessionTitle => _id ? 'Cabut sesi ini?' : 'Revoke this session?';
  String get revokeSessionDesc => _id
      ? 'Perangkat tersebut harus login ulang.'
      : 'That device will need to sign in again.';
  String get logoutAll =>
      _id ? 'Keluar dari semua perangkat' : 'Sign out from all devices';
  String get logoutAllConfirm => _id
      ? 'Semua sesi akan dihentikan, termasuk di perangkat ini.'
      : 'All sessions will be ended, including on this device.';
  String get lastActive => _id ? 'Terakhir aktif' : 'Last active';
  String get unknownDevice => _id ? 'Perangkat tidak dikenal' : 'Unknown device';
  String get noSessions => _id ? 'Tidak ada sesi aktif' : 'No active sessions';
  String get about => _id ? 'Tentang' : 'About';
  String get aboutDesc => _id
      ? 'SmartAbsen v1.0.0 — absensi digital sekolah.'
      : 'SmartAbsen v1.0.0 — digital school attendance.';
  String get account => _id ? 'Akun' : 'Account';

  // ------------------------------------------------------------------ Lock
  String get lockTitle => _id ? 'SmartAbsen terkunci' : 'SmartAbsen is locked';
  String get lockSubtitle =>
      _id ? 'Masukkan PIN untuk membuka' : 'Enter your PIN to unlock';
  String get unlockWithBiometric =>
      _id ? 'Buka dengan biometrik' : 'Unlock with biometrics';
  String get unlockReason => _id
      ? 'Buka kunci SmartAbsen dengan biometrik'
      : 'Unlock SmartAbsen with biometrics';
  String get wrongPin => _id ? 'PIN salah' : 'Wrong PIN';
  String get unlock => _id ? 'Buka' : 'Unlock';

  // ------------------------------------------------------------- Validasi
  String get fieldRequired => _id ? 'Wajib diisi' : 'Required';
  String get emailInvalid =>
      _id ? 'Format email tidak valid' : 'Invalid email format';
  String get passwordTooShort => _id ? 'Minimal 8 karakter' : 'At least 8 characters';
  String get passwordNeedsLetterNumber => _id
      ? 'Harus mengandung huruf dan angka'
      : 'Must contain letters and numbers';
  String get passwordMismatch => _id
      ? 'Konfirmasi kata sandi tidak sama'
      : 'Password confirmation does not match';
  String get phoneInvalid => _id ? 'Nomor HP tidak valid' : 'Invalid phone number';
  String get otpInvalid =>
      _id ? 'Kode OTP harus 6 digit' : 'OTP code must be 6 digits';
  String get pinInvalid => _id ? 'PIN harus 6 digit' : 'PIN must be 6 digits';
  String get idNumberInvalid => _id
      ? 'Harus 5-20 digit angka'
      : 'Must be 5-20 digits';
  String get roleRequired => _id ? 'Pilih peran terlebih dahulu' : 'Choose a role first';
  String get classRequired => _id ? 'Pilih kelas' : 'Select a class';

  // ------------------------------------------------------ Pesan & notifikasi
  String get loginSuccess => _id ? 'Berhasil masuk!' : 'Signed in!';
  String get registerSuccess =>
      _id ? 'Akun berhasil dibuat!' : 'Account created!';
  String get otpSent => _id ? 'Kode OTP dikirim ke email' : 'OTP code sent to your email';
  String get otpVerified => _id ? 'Kode terverifikasi' : 'Code verified';
  String get passwordResetSuccess => _id
      ? 'Kata sandi berhasil diubah. Silakan masuk.'
      : 'Password changed. Please sign in.';
  String get sessionRevoked => _id ? 'Sesi dicabut' : 'Session revoked';
  String get loggedOutAll =>
      _id ? 'Semua sesi dihentikan' : 'All sessions ended';
  String get lockEnabled => _id ? 'Kunci aplikasi aktif' : 'App lock enabled';
  String get lockDisabled => _id ? 'Kunci aplikasi nonaktif' : 'App lock disabled';
  String get googleNotConfigured => _id
      ? 'Google Sign-In belum dikonfigurasi (GOOGLE_WEB_CLIENT_ID kosong).'
      : 'Google Sign-In is not configured (GOOGLE_WEB_CLIENT_ID is empty).';
  String get googleCancelled =>
      _id ? 'Login Google dibatalkan' : 'Google sign-in cancelled';
  String get googleFailed => _id ? 'Login Google gagal' : 'Google sign-in failed';
  String get pageNotFound =>
      _id ? 'Halaman tidak ditemukan' : 'Page not found';
  String get debugOtp => _id ? 'OTP (debug)' : 'OTP (debug)';

  // ---------------------------------------------------------- Profil & sandi
  String get editProfile => _id ? 'Edit profil' : 'Edit profile';
  String get editProfileDesc => _id
      ? 'Ubah nama, kontak, dan data diri.'
      : 'Update your name, contact, and personal details.';
  String get bio => _id ? 'Tentang saya' : 'About me';
  String get birthDate => _id ? 'Tanggal lahir' : 'Date of birth';
  String get address => _id ? 'Alamat' : 'Address';
  String get avatarUrl => _id ? 'URL foto profil' : 'Profile photo URL';
  String get avatarUrlInvalid => _id ? 'URL tidak valid' : 'Invalid URL';
  String get pickDate => _id ? 'Pilih tanggal' : 'Pick a date';
  String get clear => _id ? 'Hapus' : 'Clear';
  String get nameTooShort =>
      _id ? 'Minimal 2 karakter' : 'At least 2 characters';
  String get profileUpdated =>
      _id ? 'Profil berhasil disimpan' : 'Profile saved';
  String get changePassword => _id ? 'Ganti kata sandi' : 'Change password';
  String get changePasswordDesc => _id
      ? 'Perangkat lain harus login ulang setelah diganti.'
      : 'Other devices will need to sign in again afterwards.';
  String get currentPassword => _id ? 'Kata sandi saat ini' : 'Current password';
  String get currentPasswordHint => _id
      ? 'Kosongkan bila akun dibuat lewat Google'
      : 'Leave empty for accounts created with Google';
  String get passwordChanged =>
      _id ? 'Kata sandi berhasil diubah' : 'Password changed';
  String passwordChangedRevoked(int count) => _id
      ? '$count sesi lain dihentikan'
      : '$count other sessions were ended';

  // ------------------------------------------------------------------ Admin
  String get adminPanel => _id ? 'Panel Admin' : 'Admin Panel';
  String get adminPanelDesc => _id
      ? 'Kelola akun, laporan, dan aktivitas sekolah.'
      : 'Manage accounts, reports, and school activity.';
  String get noAdminAccess => _id ? 'Akses admin tidak tersedia' : 'No admin access';
  String get noAdminAccessDesc => _id
      ? 'Akunmu tidak punya permission untuk fitur admin.'
      : 'Your account has no permission for admin features.';
  String get schoolOverview => _id ? 'Ringkasan sekolah' : 'School overview';
  String get totalAccounts => _id ? 'Total akun' : 'Total accounts';
  String get pendingAccounts => _id ? 'Menunggu verifikasi' : 'Awaiting verification';
  String get activeClasses => _id ? 'Kelas aktif' : 'Active classes';
  String get subjects => _id ? 'Mata pelajaran' : 'Subjects';
  String get users => _id ? 'Pengguna' : 'Users';
  String get usersDesc => _id
      ? 'Cari akun, setujui pendaftar, dan atur status.'
      : 'Search accounts, approve sign-ups, and manage status.';
  String get reports => _id ? 'Laporan absensi' : 'Attendance reports';
  String get reportsDesc => _id
      ? 'Rekap kehadiran per siswa dan per hari.'
      : 'Attendance recap per student and per day.';
  String get auditLog => 'Audit log';
  String get auditLogDesc => _id
      ? 'Riwayat aktivitas penting di sistem.'
      : 'History of important system activity.';
  String get searchUsers => _id ? 'Cari nama atau email' : 'Search name or email';
  String get allStatuses => _id ? 'Semua' : 'All';
  String get noUsers => _id ? 'Tidak ada akun' : 'No accounts';
  String get noUsersDesc => _id
      ? 'Coba ubah filter atau kata kunci pencarian.'
      : 'Try changing the filters or search keyword.';
  String get accountDetail => _id ? 'Detail akun' : 'Account details';
  String get approve => _id ? 'Setujui' : 'Approve';
  String get reject => _id ? 'Tolak' : 'Reject';
  String get suspend => _id ? 'Tangguhkan' : 'Suspend';
  String get activate => _id ? 'Aktifkan' : 'Activate';
  String get reason => _id ? 'Alasan' : 'Reason';
  String get reasonRequired => _id ? 'Alasan wajib diisi' : 'A reason is required';
  String get approveTitle => _id ? 'Setujui akun' : 'Approve account';
  String get approveRoleHint => _id
      ? 'Pilih peran yang diberikan ke akun ini.'
      : 'Choose the role granted to this account.';
  String get userStatusUpdated =>
      _id ? 'Status akun diperbarui' : 'Account status updated';
  String get registeredAt => _id ? 'Terdaftar' : 'Registered';
  String get lastLogin => _id ? 'Login terakhir' : 'Last login';
  String get never => _id ? 'Belum pernah' : 'Never';
  String get previous => _id ? 'Sebelumnya' : 'Previous';
  String get nextPage => _id ? 'Berikutnya' : 'Next';
  String pageOf(int page, int total) =>
      _id ? 'Hal. $page dari $total' : 'Page $page of $total';
  String get allActions => _id ? 'Semua aksi' : 'All actions';
  String get noAuditLogs => _id ? 'Belum ada aktivitas' : 'No activity yet';
  String get noAuditLogsDesc => _id
      ? 'Aktivitas penting akan tercatat di sini.'
      : 'Important activity will be recorded here.';
  String get byActor => _id ? 'Oleh' : 'By';
  String get systemActor => _id ? 'Sistem' : 'System';
  String get fromDate => _id ? 'Dari' : 'From';
  String get toDate => _id ? 'Sampai' : 'To';
  String get attendanceRate => _id ? 'Tingkat kehadiran' : 'Attendance rate';
  String get totalRecords => _id ? 'Total catatan' : 'Total records';
  String get students => _id ? 'Siswa' : 'Students';
  String get dailyRecap => _id ? 'Rekap harian' : 'Daily recap';
  String get studentRecap => _id ? 'Rekap per siswa' : 'Per-student recap';
  String get noReport => _id ? 'Belum ada data' : 'No data yet';
  String get noReportDesc => _id
      ? 'Tidak ada catatan absensi pada rentang ini.'
      : 'There are no attendance records in this range.';
  String get statusPresent => _id ? 'Hadir' : 'Present';
  String get statusLate => _id ? 'Terlambat' : 'Late';
  String get statusLeave => _id ? 'Izin' : 'Leave';
  String get statusSick => _id ? 'Sakit' : 'Sick';
  String get statusAbsent => _id ? 'Alpa' : 'Absent';

  // ------------------------------------------------------ Impor/ekspor Excel
  String get excelMenu => _id ? 'Menu Excel' : 'Excel menu';
  String get exportMenu => _id ? 'Ekspor laporan' : 'Export report';
  String get exportExcel => _id ? 'Ekspor Excel' : 'Export Excel';
  String get exportPdf => _id ? 'Ekspor PDF' : 'Export PDF';
  String get importExcel => _id ? 'Impor Excel' : 'Import Excel';
  String get downloadTemplate => _id ? 'Unduh template' : 'Download template';
  String get fileReady => _id ? 'File siap disimpan' : 'File is ready to save';
  String get shareFailed =>
      _id ? 'Gagal membuka menu simpan' : 'Could not open the save menu';
  String get pickFileFailed =>
      _id ? 'Gagal membuka pemilih file' : 'Could not open the file picker';
  String get importResultTitle => _id ? 'Hasil impor' : 'Import result';
  String get importTotal => _id ? 'Total' : 'Total';
  String get importCreated => _id ? 'Dibuat' : 'Created';
  String get importUpdated => _id ? 'Diperbarui' : 'Updated';
  String get importFailed => _id ? 'Gagal' : 'Failed';
  String get importFailedRows => _id ? 'Baris yang gagal' : 'Failed rows';
  String rowNumber(int row) => _id ? 'Baris $row' : 'Row $row';
  String moreRows(int count) =>
      _id ? '+$count baris lainnya' : '+$count more rows';

  // ---------------------------------------------------------- Mascot bubble
  String get mascotGreeting =>
      _id ? 'Halo! Siap absen hari ini?' : 'Hi! Ready to check in today?';
  String get mascotLogin => _id ? 'Aku tungguin, ya!' : "I'll wait for you!";
  String get mascotPending => _id
      ? 'Sabar ya, admin lagi cek data kamu~'
      : 'Hang on, the admin is reviewing your data~';
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocalizations.supportedLocales
          .any((supported) => supported.languageCode == locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture<AppLocalizations>(AppLocalizations(locale));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
