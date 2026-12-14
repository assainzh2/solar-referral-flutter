/// The experiments the app knows how to render. Variants and weights come
/// from remote config; the names here are what the UI switches on.
abstract final class BatteryCardCopy {
  static const key = 'battery_card_copy';
  static const control = 'control';
  static const personal = 'personal';
}

abstract final class ReferralTrigger {
  static const key = 'referral_trigger';
  static const settingsEntry = 'settings_entry';
  static const savingsMoment = 'savings_moment';
}

/// Feature flag that switches the whole referral programme on or off.
const referralProgramFlag = 'referral_program';
