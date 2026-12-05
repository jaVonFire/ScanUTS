/// Public project settings. Authorization is enforced by Supabase Auth and RLS.
/// These values can be overridden at build time; never add a secret/service key.
abstract final class SupabaseConfig {
  static const url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://plmtdnixcxnbnpwnuopa.supabase.co',
  );
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_M1VYGU_UXVILZ4iJo_AzNA_oC-7ZYuV',
  );
  static const authRedirect = 'co.scanuts.app://auth-callback';
  static const inviteFunction = String.fromEnvironment(
    'SUPABASE_INVITE_FUNCTION',
    defaultValue: 'swift-processor',
  );
}
