part of 'settings_bloc.dart';

abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object?> get props => [];
}

class LoadSettingsEvent extends SettingsEvent {
  const LoadSettingsEvent();
}

class UpdateUnitsEvent extends SettingsEvent {
  final String units;

  const UpdateUnitsEvent(this.units);

  @override
  List<Object?> get props => [units];
}

class UpdateLanguageEvent extends SettingsEvent {
  final String language;

  const UpdateLanguageEvent(this.language);

  @override
  List<Object?> get props => [language];
}

class ExportDataEvent extends SettingsEvent {
  const ExportDataEvent();
}

class DeleteAccountEvent extends SettingsEvent {
  const DeleteAccountEvent();
}

class PurchasePremiumEvent extends SettingsEvent {
  final String planId;

  const PurchasePremiumEvent(this.planId);

  @override
  List<Object?> get props => [planId];
}

class RestorePurchasesEvent extends SettingsEvent {
  const RestorePurchasesEvent();
}

class RedeemPromoCodeEvent extends SettingsEvent {
  final String code;

  const RedeemPromoCodeEvent(this.code);

  @override
  List<Object?> get props => [code];
}

class PremiumStatusChangedEvent extends SettingsEvent {
  final bool isPremium;

  const PremiumStatusChangedEvent(this.isPremium);

  @override
  List<Object?> get props => [isPremium];
}

class SyncWidgetsEvent extends SettingsEvent {
  const SyncWidgetsEvent();
}
