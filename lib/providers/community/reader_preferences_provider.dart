import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:medito/constants/strings/shared_preference_constants.dart';
import 'package:medito/providers/shared_preference/shared_preference_provider.dart';

/// Campos que el lector de textos muestra. Se recuerdan entre aperturas.
class ReaderPreferences {
  const ReaderPreferences({
    this.showTibetan = true,
    this.showPhonetics = true,
    this.showTranslation = true,
  });

  final bool showTibetan;
  final bool showPhonetics;
  final bool showTranslation;

  ReaderPreferences copyWith({
    bool? showTibetan,
    bool? showPhonetics,
    bool? showTranslation,
  }) => ReaderPreferences(
    showTibetan: showTibetan ?? this.showTibetan,
    showPhonetics: showPhonetics ?? this.showPhonetics,
    showTranslation: showTranslation ?? this.showTranslation,
  );
}

enum ReaderField { tibetan, phonetics, translation }

final readerPreferencesProvider =
    NotifierProvider<ReaderPreferencesNotifier, ReaderPreferences>(
      ReaderPreferencesNotifier.new,
    );

class ReaderPreferencesNotifier extends Notifier<ReaderPreferences> {
  static const _keys = {
    ReaderField.tibetan: SharedPreferenceConstants.communityReaderShowTibetan,
    ReaderField.phonetics:
        SharedPreferenceConstants.communityReaderShowPhonetics,
    ReaderField.translation:
        SharedPreferenceConstants.communityReaderShowTranslation,
  };

  @override
  ReaderPreferences build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    bool read(ReaderField field) => prefs.getBool(_keys[field]!) ?? true;
    return ReaderPreferences(
      showTibetan: read(ReaderField.tibetan),
      showPhonetics: read(ReaderField.phonetics),
      showTranslation: read(ReaderField.translation),
    );
  }

  Future<void> set(ReaderField field, bool visible) async {
    state = switch (field) {
      ReaderField.tibetan => state.copyWith(showTibetan: visible),
      ReaderField.phonetics => state.copyWith(showPhonetics: visible),
      ReaderField.translation => state.copyWith(showTranslation: visible),
    };
    await ref.read(sharedPreferencesProvider).setBool(_keys[field]!, visible);
  }
}
