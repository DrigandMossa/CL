import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

/// Plays WAV audio with the Windows built-in PlaySound API (winmm.dll).
///
/// This needs no codecs or media components, so it works on every Windows PC,
/// including editions without Media Foundation.
class WindowsSound {
  WindowsSound._();

  static const _sndAsync = 0x0001;
  static const _sndNoDefault = 0x0002;
  static const _sndMemory = 0x0004;

  static final _playSound = DynamicLibrary.open(
    'winmm.dll',
  ).lookupFunction<Int32 Function(Pointer<Void>, IntPtr, Uint32), int Function(Pointer<Void>, int, int)>('PlaySoundW');

  static Pointer<Uint8>? _buffer;

  static void stop() {
    _playSound(nullptr, 0, 0);
    final b = _buffer;
    _buffer = null;
    if (b != null) calloc.free(b);
  }

  /// Plays a whole WAV file held in memory. The copy stays alive until the next call.
  static bool playBytes(Uint8List wav) {
    stop();
    final b = calloc<Uint8>(wav.length);
    b.asTypedList(wav.length).setAll(0, wav);
    _buffer = b;
    return _playSound(b.cast(), 0, _sndMemory | _sndAsync | _sndNoDefault) != 0;
  }
}
