import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Natural, realistic coach presets.
/// Pitch is kept at 1.0 (unwarped) so voices sound genuinely human instead of
/// robotic or pitch-shifted. Distinct personas map to real installed voices
/// via [genderHint] and gentle natural speaking cadence ([speechRate]).
enum CoachVoicePreset {
  natural('Best Natural Voice (HD)', 1.0, 0.96, null),
  calmFemale('Female Coach (Natural)', 1.0, 0.94, 'female'),
  deepMale('Male Coach (Natural)', 1.0, 0.95, 'male'),
  crispFast('Energetic Pace', 1.0, 1.03, null);

  const CoachVoicePreset(
    this.label,
    this.pitch,
    this.speechRate,
    this.genderHint,
  );

  final String label;
  final double pitch;
  final double speechRate;
  final String? genderHint;
}

class DeviceTtsVoice {
  const DeviceTtsVoice({
    required this.name,
    required this.locale,
    required this.label,
    this.qualityLabel = 'Natural',
    this.isNetwork = false,
  });

  final String name;
  final String locale;
  final String label;
  final String qualityLabel;
  final bool isNetwork;
}

class TtsEngineInfo {
  const TtsEngineInfo({
    required this.engine,
    required this.hasHdVoice,
    required this.bestQuality,
  });

  final String engine;
  final bool hasHdVoice;
  final int bestQuality;
}

/// Realistic voice coach backed by Google Speech Services / Android's highest
/// quality TextToSpeech voices (`com.bloomi.app/tts`) with natural unwarped
/// pitch, audio focus ducking, queue clearing, and HD voice ranking.
class ExerciseVoiceService {
  static const MethodChannel _channel = MethodChannel('com.bloomi.app/tts');
  static const String _prefPreset = 'guided_exercise_voice_preset';
  static const String _prefVoiceName = 'guided_exercise_voice_name';

  CoachVoicePreset _preset = CoachVoicePreset.natural;
  String? _selectedVoiceName;
  bool _loaded = false;
  DateTime? _previewSuppressUntil;

  CoachVoicePreset get preset => _preset;
  String? get selectedVoiceName => _selectedVoiceName;

  bool get isPreviewing {
    final until = _previewSuppressUntil;
    return until != null && DateTime.now().isBefore(until);
  }

  void markPreviewing({Duration duration = const Duration(seconds: 3)}) {
    _previewSuppressUntil = DateTime.now().add(duration);
  }

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedPreset = prefs.getString(_prefPreset);
      if (savedPreset != null) {
        _preset = CoachVoicePreset.values.firstWhere(
          (p) => p.name == savedPreset,
          orElse: () => CoachVoicePreset.natural,
        );
      }
      final savedName = prefs.getString(_prefVoiceName);
      _selectedVoiceName =
          (savedName != null && savedName.isNotEmpty) ? savedName : null;
    } catch (_) {}
  }

  Future<bool> setSelection({
    CoachVoicePreset? preset,
    String? voiceName,
    bool clearVoiceName = false,
  }) async {
    await ensureLoaded();
    if (preset != null) _preset = preset;
    if (clearVoiceName) {
      _selectedVoiceName = null;
    } else if (voiceName != null) {
      _selectedVoiceName = voiceName.isEmpty ? null : voiceName;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefPreset, _preset.name);
      if (_selectedVoiceName != null && _selectedVoiceName!.isNotEmpty) {
        await prefs.setString(_prefVoiceName, _selectedVoiceName!);
      } else {
        await prefs.remove(_prefVoiceName);
      }
    } catch (_) {}

    await stop();
    try {
      final ok = await _channel.invokeMethod<bool>('setVoice', {
        'pitch': _preset.pitch,
        'speechRate': _preset.speechRate,
        'clearVoice':
            _selectedVoiceName == null && _preset.genderHint == null,
        if (_selectedVoiceName != null) 'voiceName': _selectedVoiceName,
        if (_selectedVoiceName == null && _preset.genderHint != null)
          'genderHint': _preset.genderHint,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Clears any selected custom voice and restores the highest-quality natural
  /// system voice immediately.
  Future<void> clearVoice() async {
    _preset = CoachVoicePreset.natural;
    _selectedVoiceName = null;
    _loaded = true;
    await stop();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefPreset);
      await prefs.remove(_prefVoiceName);
    } catch (_) {}
    try {
      await _channel.invokeMethod<bool>('clearVoice');
    } catch (_) {}
  }

  Future<TtsEngineInfo> getEngineInfo() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getEngineInfo');
      return TtsEngineInfo(
        engine: (raw?['engine'] ?? 'system').toString(),
        hasHdVoice: (raw?['hasHdVoice'] ?? 'false').toString() == 'true',
        bestQuality: int.tryParse((raw?['bestQuality'] ?? '0').toString()) ?? 0,
      );
    } catch (_) {
      return const TtsEngineInfo(
        engine: 'system',
        hasHdVoice: false,
        bestQuality: 0,
      );
    }
  }

  Future<void> openTtsSettings() async {
    try {
      await _channel.invokeMethod<bool>('openTtsSettings');
    } catch (_) {}
  }

  String _formatVoiceLabel({
    required String name,
    required String locale,
    required String displayLanguage,
    required String qualityLabel,
    required String gender,
    required int index,
  }) {
    final lower = name.toLowerCase();
    String? tag;
    if (gender == 'female' || lower.contains('female')) {
      tag = 'Female';
    } else if (gender == 'male' || lower.contains('male')) {
      tag = 'Male';
    }
    final lang = displayLanguage.isNotEmpty ? displayLanguage : locale;
    if (tag != null) {
      return '$qualityLabel · $tag · $lang';
    }
    return '$qualityLabel Voice $index · $lang';
  }

  Future<List<DeviceTtsVoice>> getInstalledVoices() async {
    try {
      final raw = await _channel.invokeListMethod<dynamic>('getVoices');
      if (raw == null) return const [];
      final out = <DeviceTtsVoice>[];
      var idx = 1;
      for (final item in raw) {
        if (item is! Map<dynamic, dynamic>) continue;
        final name = (item['name'] ?? '').toString();
        final locale = (item['locale'] ?? '').toString();
        final displayLanguage = (item['displayLanguage'] ?? '').toString();
        final qualityLabel = (item['qualityLabel'] ?? 'Natural').toString();
        final gender = (item['gender'] ?? '').toString();
        final isNetwork = (item['network'] ?? '').toString() == 'true';
        if (name.isEmpty) continue;
        out.add(
          DeviceTtsVoice(
            name: name,
            locale: locale,
            qualityLabel: qualityLabel,
            isNetwork: isNetwork,
            label: _formatVoiceLabel(
              name: name,
              locale: locale,
              displayLanguage: displayLanguage,
              qualityLabel: qualityLabel,
              gender: gender,
              index: idx,
            ),
          ),
        );
        idx++;
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<void> speak(String text, {bool interrupt = true}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    await ensureLoaded();
    try {
      await _channel.invokeMethod<bool>(
        'speak',
        {
          'text': trimmed,
          'interrupt': interrupt,
          'pitch': _preset.pitch,
          'speechRate': _preset.speechRate,
          'clearVoice':
              _selectedVoiceName == null && _preset.genderHint == null,
          if (_selectedVoiceName != null) 'voiceName': _selectedVoiceName,
          if (_selectedVoiceName == null && _preset.genderHint != null)
            'genderHint': _preset.genderHint,
        },
      );
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod<bool>('stop');
    } catch (_) {}
  }
}
