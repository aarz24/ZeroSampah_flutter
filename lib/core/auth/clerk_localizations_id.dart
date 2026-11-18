import 'package:clerk_flutter/clerk_flutter.dart';

/// Indonesian UI strings for the pinned Clerk Flutter SDK.
/// Server errors stay generic so implementation details never reach the UI.
class ClerkSdkLocalizationsId extends ClerkSdkLocalizations {
  ClerkSdkLocalizationsId() : super('id');

  @override
  String aLengthOfBetweenMINAndMAX(int min, int max) =>
      'panjang antara $min dan $max karakter';

  @override
  String aLengthOfMINOrGreater(int min) => 'panjang minimal $min karakter';

  @override
  String get aLowercaseLetter => 'huruf kecil';

  @override
  String get aNumber => 'angka';

  @override
  String aSpecialCharacter(String chars) => 'karakter khusus ($chars)';

  @override
  String get abandoned => 'dibatalkan';

  @override
  String get acceptTerms =>
      'Saya menyetujui Ketentuan Layanan dan Kebijakan Privasi';

  @override
  String get active => 'aktif';

  @override
  String get addAccount => 'Tambah akun';

  @override
  String get addDomain => 'Tambah domain';

  @override
  String get addEmailAddress => 'Tambah alamat email';

  @override
  String get addPasskey => 'Tambah kunci akses';

  @override
  String get addPhoneNumber => 'Tambah nomor telepon';

  @override
  String get alreadyHaveAnAccount => 'Sudah punya akun?';

  @override
  String get anUppercaseLetter => 'huruf kapital';

  @override
  String get and => 'dan';

  @override
  String get areYouSure => 'Anda yakin?';

  @override
  String authenticationServiceError(String arg) =>
      'Layanan autentikasi belum tersedia. Silakan coba lagi.';

  @override
  String get authenticatorApp => 'aplikasi autentikator';

  @override
  String get automaticInvitation => 'Undangan otomatis';

  @override
  String get automaticSuggestion => 'Saran otomatis';

  @override
  String get back => 'Kembali';

  @override
  String get backupCode => 'kode cadangan';

  @override
  String get cancel => 'Batal';

  @override
  String get cannotDeleteSelf =>
      'Anda tidak memiliki izin untuk menghapus akun ini';

  @override
  String clickOnTheLinkThatsBeenSentTo(String identifier) =>
      'Buka tautan yang dikirim ke $identifier, lalu kembali ke sini';

  @override
  String get clickOnTheLinkThatsBeenSentToYou =>
      'Buka tautan yang dikirimkan kepada Anda, lalu kembali ke sini';

  @override
  String get complete => 'selesai';

  @override
  String get connectAccount => 'Hubungkan akun';

  @override
  String get connectedAccounts => 'Akun terhubung';

  @override
  String get cont => 'Lanjutkan';

  @override
  String get createOrganization => 'Buat organisasi';

  @override
  String get created => 'Dibuat';

  @override
  String get developmentMode => 'Mode pengembangan';

  @override
  String get didntReceiveCode => 'Belum menerima kode?';

  @override
  String get domainName => 'Nama domain';

  @override
  String get dontHaveAnAccount => 'Belum punya akun?';

  @override
  String get edit => 'Ubah';

  @override
  String get emailAddress => 'alamat email';

  @override
  String get emailAddressConcise => 'email';

  @override
  String get emailAddresses => 'Alamat email';

  @override
  String get enrollment => 'Pendaftaran';

  @override
  String get enrollmentMode => 'Mode pendaftaran:';

  @override
  String get enterOneOfYourBackupCodes =>
      'Masukkan salah satu kode cadangan Anda';

  @override
  String get enterTheCodeFromYourAuthenticatorApp =>
      'Masukkan kode dari aplikasi autentikator';

  @override
  String enterTheCodeSentTo(String identifier) =>
      'Masukkan kode yang dikirim ke $identifier';

  @override
  String get enterTheCodeSentToYou =>
      'Masukkan kode yang telah dikirimkan kepada Anda';

  @override
  String get enterTheCodeSentToYouByEmail =>
      'Masukkan kode yang dikirim melalui email';

  @override
  String get enterTheCodeSentToYouByTextMessage =>
      'Masukkan kode yang dikirim melalui SMS';

  @override
  String get enterYourOrganizationDetailsToContinue =>
      'Masukkan detail organisasi untuk melanjutkan';

  @override
  String get enterYourPassword => 'Masukkan kata sandi';

  @override
  String get expired => 'kedaluwarsa';

  @override
  String externalError(String arg) =>
      'Layanan terkait belum tersedia. Silakan coba lagi.';

  @override
  String get failed => 'gagal';

  @override
  String get firstName => 'nama depan';

  @override
  String get forgottenPassword => 'Lupa kata sandi?';

  @override
  String get generalDetails => 'Informasi umum';

  @override
  String invalidEmailAddress(String address) =>
      'Alamat email tidak valid: $address';

  @override
  String invalidPhoneNumber(String number) =>
      'Nomor telepon tidak valid: $number';

  @override
  String get join => 'GABUNG';

  @override
  String jwtPoorlyFormatted(String arg) =>
      'Sesi tidak valid. Silakan masuk kembali.';

  @override
  String get lastName => 'nama belakang';

  @override
  String get lastUsed => 'Terakhir digunakan';

  @override
  String get leave => 'Keluar';

  @override
  String leaveOrg(String organization) => 'Keluar dari $organization';

  @override
  String get leaveOrganization => 'Keluar dari organisasi';

  @override
  String get legalAcceptanceRequired =>
      'Setujui ketentuan layanan untuk melanjutkan pendaftaran';

  @override
  String get loading => 'Memuat...';

  @override
  String get logo => 'Logo';

  @override
  String get longDateFormat => 'd MMMM y, HH:mm';

  @override
  String get manualInvitation => 'Undangan manual';

  @override
  String get missingRequirements => 'persyaratan belum lengkap';

  @override
  String get myOrganization => 'Organisasi saya';

  @override
  String get name => 'Nama';

  @override
  String get needsFirstFactor => 'perlu verifikasi tahap pertama';

  @override
  String get needsIdentifier => 'perlu identitas akun';

  @override
  String get needsSecondFactor => 'perlu verifikasi tahap kedua';

  @override
  String get newPassword => 'Kata sandi baru';

  @override
  String get newPasswordConfirmation => 'Konfirmasi kata sandi baru';

  @override
  String noAssociatedCodeRetrievalMethod(String arg) =>
      'Metode pengiriman kode belum tersedia';

  @override
  String noAssociatedStrategy(String arg) => 'Metode masuk ini belum tersedia';

  @override
  String get noInitialCodeHasBeenSetUpToResend =>
      'Belum ada kode yang dapat dikirim ulang';

  @override
  String noSessionFoundForUser(String arg) =>
      'Sesi belum ditemukan. Silakan masuk kembali.';

  @override
  String get noSessionTokenRetrieved =>
      'Sesi belum tersedia. Silakan masuk kembali';

  @override
  String noStageForStatus(String arg) =>
      'Langkah verifikasi belum tersedia. Silakan coba lagi.';

  @override
  String noSuchFirstFactorStrategy(String arg) =>
      'Metode verifikasi pertama ini belum didukung';

  @override
  String noSuchSecondFactorStrategy(String arg) =>
      'Metode verifikasi kedua ini belum didukung';

  @override
  String noUserAttributeForField(String arg) =>
      'Informasi akun yang diperlukan belum tersedia';

  @override
  String get ok => 'OK';

  @override
  String get optional => '(opsional)';

  @override
  String get or => 'atau';

  @override
  String get organizationProfile => 'Profil organisasi';

  @override
  String get organizations => 'Organisasi';

  @override
  String get passkey => 'kunci akses';

  @override
  String get passkeys => 'Kunci akses';

  @override
  String get password => 'Kata sandi';

  @override
  String get passwordConfirmation => 'konfirmasi kata sandi';

  @override
  String get passwordMatchError => 'Kata sandi dan konfirmasinya harus sama';

  @override
  String get passwordMustBeSupplied => 'Kata sandi wajib diisi';

  @override
  String get passwordRequires => 'Kata sandi harus memiliki:';

  @override
  String get pending => 'menunggu';

  @override
  String get personalAccount => 'Akun pribadi';

  @override
  String get phoneNumber => 'nomor telepon';

  @override
  String get phoneNumberConcise => 'telepon';

  @override
  String get phoneNumbers => 'Nomor telepon';

  @override
  String get pleaseAddRequiredInformation =>
      'Masih ada informasi yang belum lengkap. Lengkapi isian wajib';

  @override
  String get pleaseChooseAnAccountToConnect =>
      'Pilih akun yang akan dihubungkan';

  @override
  String get pleaseEnterYourIdentifier =>
      'Masukkan email, nomor telepon, atau nama pengguna';

  @override
  String get primary => 'UTAMA';

  @override
  String get privacyPolicy => 'Kebijakan Privasi';

  @override
  String get profile => 'Profil';

  @override
  String get profileDetails => 'Detail profil';

  @override
  String get recommendSize => 'Gunakan rasio 1:1 dengan ukuran maksimal 5 MB.';

  @override
  String get requiredField => '(wajib)';

  @override
  String get requiredFieldsAreMissing => 'Isian wajib belum lengkap';

  @override
  String get resend => 'Kirim ulang';

  @override
  String get resetFailed =>
      'Pengaturan ulang kata sandi gagal. Kode baru telah dikirimkan.';

  @override
  String get resetPassword => 'Atur ulang kata sandi dan masuk';

  @override
  String get selectAccount => 'Pilih akun untuk melanjutkan';

  @override
  String get sendMeTheCode => 'Kirim kode pengaturan ulang';

  @override
  String serverErrorResponse(String arg) =>
      'Server belum dapat memproses permintaan. Periksa isian dan coba lagi.';

  @override
  String get setUpYourOrganization => 'Siapkan organisasi Anda';

  @override
  String get signIn => 'Masuk';

  @override
  String get signInByCodeSentToYourEmail => 'Kirim kode ke email';

  @override
  String signInByEmailCode(String arg) => 'Kirim kode email ke $arg';

  @override
  String signInByEmailLink(String arg) => 'Kirim tautan email ke $arg';

  @override
  String get signInByEnteringOneOfYourBackupCodes => 'Gunakan kode cadangan';

  @override
  String get signInByLinkSentToYourEmail => 'Kirim tautan ke email';

  @override
  String signInBySMSCode(String arg) => 'Kirim kode SMS ke $arg';

  @override
  String get signInBySMSCodeToYourPhone => 'Kirim kode ke telepon';

  @override
  String signInTo(String name) => 'Masuk ke $name';

  @override
  String get signInUsingEnterpriseSSO => 'Masuk dengan SSO organisasi';

  @override
  String get signInUsingYourAuthenticatorApp => 'Gunakan aplikasi autentikator';

  @override
  String get signInWithOneOfYourBackupCodes =>
      'Gunakan salah satu kode cadangan';

  @override
  String get signOut => 'Keluar';

  @override
  String signOutIdentifier(String identifier) => 'Keluar dari $identifier';

  @override
  String get signOutOfAllAccounts => 'Keluar dari semua akun';

  @override
  String get signUp => 'Daftar';

  @override
  String signUpTo(String name) => 'Daftar ke $name';

  @override
  String get slug => 'Nama tautan';

  @override
  String get slugUrl => 'URL tautan';

  @override
  String get switchTo => 'Beralih ke';

  @override
  String get termsOfService => 'Ketentuan Layanan';

  @override
  String get tooManyRetries => 'Server sedang sibuk. Silakan coba lagi nanti.';

  @override
  String get transferable => 'dapat dipindahkan';

  @override
  String get twoStepVerification => 'Verifikasi dua langkah';

  @override
  String typeTypeInvalid(String type) => 'Jenis $type tidak valid';

  @override
  String unknownError(String arg) => 'Terjadi kendala. Silakan coba lagi.';

  @override
  String unsupportedPasswordResetStrategy(String arg) =>
      'Metode pengaturan ulang kata sandi belum didukung';

  @override
  String get unverified => 'belum diverifikasi';

  @override
  String get usePasskeyInstead => 'Gunakan kunci akses';

  @override
  String get username => 'nama pengguna';

  @override
  String get verificationEmailAddress => 'Verifikasi alamat email';

  @override
  String get verificationPhoneNumber => 'Verifikasi nomor telepon';

  @override
  String get verified => 'terverifikasi';

  @override
  String get verifiedDomains => 'Domain terverifikasi';

  @override
  String get verifyYourEmailAddress => 'Verifikasi alamat email Anda';

  @override
  String get verifyYourPhoneNumber => 'Verifikasi nomor telepon Anda';

  @override
  String get viaAutomaticInvitation => 'melalui undangan otomatis';

  @override
  String get viaAutomaticSuggestion => 'melalui saran otomatis';

  @override
  String get viaManualInvitation => 'melalui undangan manual';

  @override
  String get web3Wallet => 'dompet Web3';

  @override
  String get welcomeBackPleaseSignInToContinue =>
      'Selamat datang kembali! Masuk untuk melanjutkan';

  @override
  String get welcomePleaseFillInTheDetailsToGetStarted =>
      'Selamat datang! Lengkapi informasi untuk memulai';
}
