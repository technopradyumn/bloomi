import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Decodes a binary XZ pack created by `tools/pack_assets.py`.
///
/// Format of the decompressed payload (little-endian):
///   `[uint32 nameLen][utf8 name][uint32 dataLen][raw bytes] ...`
Map<String, Uint8List> _decodeXzPackBytes(Uint8List compressedBytes) {
  final raw = XZDecoder().decodeBytes(compressedBytes);
  final view = ByteData.sublistView(raw);
  final result = <String, Uint8List>{};
  var offset = 0;

  while (offset + 4 <= raw.length) {
    final nameLen = view.getUint32(offset, Endian.little);
    offset += 4;
    if (offset + nameLen + 4 > raw.length) break;

    final name = utf8.decode(Uint8List.sublistView(raw, offset, offset + nameLen));
    offset += nameLen;

    final dataLen = view.getUint32(offset, Endian.little);
    offset += 4;
    if (offset + dataLen > raw.length) break;

    result[name] = Uint8List.fromList(
      Uint8List.sublistView(raw, offset, offset + dataLen),
    );
    offset += dataLen;
  }

  return result;
}

/// Decodes a single-entry or multi-entry XZ pack off the UI thread in release
/// builds and returns its entries keyed by entry name.
Future<Map<String, Uint8List>> loadXzPackAsset(String assetPath) async {
  final data = await rootBundle.load(assetPath);
  final compressed = Uint8List.fromList(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
  return kReleaseMode
      ? compute(_decodeXzPackBytes, compressed)
      : _decodeXzPackBytes(compressed);
}

/// Lazy loader for chunked exercise trainer Lottie JSON packs in
/// `assets/trainer_packs/`.
class TrainerPackLoader {
  TrainerPackLoader._();

  static const int _maxCachedChunks = 2;

  static Future<Map<String, int>>? _indexFuture;
  static final Map<int, Future<Map<String, Uint8List>>> _chunkFutures = {};
  static final List<int> _lruOrder = [];

  static Future<Map<String, int>> _loadIndex() {
    return _indexFuture ??= () async {
      final raw = await rootBundle.loadString('assets/trainer_packs/index.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    }();
  }

  static Future<Map<String, Uint8List>> _loadChunk(int chunkIdx) {
    final existing = _chunkFutures[chunkIdx];
    if (existing != null) {
      _lruOrder
        ..remove(chunkIdx)
        ..add(chunkIdx);
      return existing;
    }

    final padded = chunkIdx.toString().padLeft(2, '0');
    final future = loadXzPackAsset('assets/trainer_packs/pack_$padded.xz');
    _chunkFutures[chunkIdx] = future;
    _lruOrder.add(chunkIdx);

    while (_lruOrder.length > _maxCachedChunks) {
      final evict = _lruOrder.removeAt(0);
      _chunkFutures.remove(evict);
    }

    return future;
  }

  /// Loads raw Lottie JSON bytes for `gender/view/exerciseId`.
  static Future<Uint8List?> loadExerciseBytes({
    required String gender,
    required String cameraView,
    required String exerciseId,
  }) async {
    final index = await _loadIndex();
    final chunkIdx = index[exerciseId];
    if (chunkIdx == null) return null;

    final chunk = await _loadChunk(chunkIdx);
    return chunk['$gender/$cameraView/$exerciseId'];
  }
}

/// Lazy loader for packed localization JSON files in `assets/l10n_pack/l10n.xz`.
class L10nPackLoader {
  L10nPackLoader._();

  static Future<Map<String, Uint8List>>? _packFuture;

  static Future<Map<String, Uint8List>> _loadPack() {
    return _packFuture ??= loadXzPackAsset('assets/l10n_pack/l10n.xz');
  }

  /// Loads the UTF-8 JSON string for [code] (e.g. `'hi'`, `'pt-br'`, `'manifest'`).
  static Future<String?> loadLocaleJson(String code) async {
    final pack = await _loadPack();
    final bytes = pack[code];
    if (bytes == null) return null;
    return utf8.decode(bytes);
  }
}
