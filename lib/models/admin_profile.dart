/// Administrator identities shown on the sign-in screen and profile menu.
enum AdminProfile {
  harshan(
    'Harshan',
    'Panchayat System Engineer',
    'harshan@villageassetmap.gov.in',
    'Vam-Harshan#26',
  ),
  gagan(
    'Gagan',
    'Lead GIS Administrator',
    'gagan@villageassetmap.gov.in',
    'Vam-Gagan#26',
  ),
  avanish(
    'Avanish',
    'Infrastructure Data Officer',
    'avanish@villageassetmap.gov.in',
    'Vam-Avanish#26',
  );

  const AdminProfile(this.name, this.role, this.email, this.demoPassword);

  final String name;
  final String role;
  final String email;

  /// Passcode used only when the app runs without a reachable Supabase Auth
  /// backend. Live sign-in always verifies against Supabase.
  final String demoPassword;

  String get initials => name.substring(0, 2).toUpperCase();
}
