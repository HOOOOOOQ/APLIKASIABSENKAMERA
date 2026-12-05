/// Aksi perubahan status akun yang bisa dilakukan admin.
enum UserStatusAction {
  approve('approve'),
  reject('reject'),
  suspend('suspend'),
  activate('activate');

  const UserStatusAction(this.value);

  final String value;
}
