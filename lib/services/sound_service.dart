import 'dart:math';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

class _SoundCue {
  const _SoundCue({
    this.noise = false,
    this.from = 440,
    this.to,
    this.duration = 0.2,
    this.volume = 0.15,
    this.delay = 0.0,
    this.attack,
    this.triangle = false,
    this.lowpass,
    this.sweep,
    this.highpass,
  });

  final bool noise;
  final double from;
  final double? to;
  final double duration;
  final double volume;
  final double delay;
  final double? attack;
  final bool triangle;
  final double? lowpass;
  final double? sweep;
  final double? highpass;
}

const Map<String, List<_SoundCue>> _kSoundCues = {
  'begin': [
    _SoundCue(
        noise: true, duration: 1.1, lowpass: 2000, sweep: 240, volume: 0.15),
    _SoundCue(from: 110, to: 48, duration: 1.2, volume: 0.32),
    _SoundCue(
        from: 784,
        duration: 0.5,
        volume: 0.12,
        triangle: true,
        lowpass: 3000),
    _SoundCue(
        from: 523,
        duration: 0.75,
        volume: 0.12,
        triangle: true,
        lowpass: 3000,
        delay: 0.22),
  ],
  'submit': [_SoundCue(from: 1150, duration: 0.16, attack: 0.003, volume: 0.16)],
  'reject': [
    _SoundCue(noise: true, duration: 0.22, lowpass: 420, volume: 0.2),
    _SoundCue(from: 150, to: 62, duration: 0.36, volume: 0.22, lowpass: 700),
  ],
  'tier': [
    _SoundCue(
        from: 780,
        to: 1560,
        duration: 0.07,
        volume: 0.13,
        triangle: true,
        lowpass: 2500),
  ],
  'sink': [
    _SoundCue(from: 1150, duration: 0.7, attack: 0.01, volume: 0.1),
    _SoundCue(
        noise: true, duration: 1.3, lowpass: 1400, sweep: 180, volume: 0.16),
    _SoundCue(from: 300, to: 60, duration: 1.3, volume: 0.1),
  ],
  'small': [
    _SoundCue(from: 140, to: 70, duration: 0.25, volume: 0.28, lowpass: 600),
    _SoundCue(noise: true, duration: 0.14, lowpass: 500, volume: 0.1),
  ],
  'big': [
    _SoundCue(from: 80, to: 45, duration: 0.6, volume: 0.38),
    _SoundCue(
        noise: true,
        duration: 0.7,
        lowpass: 900,
        sweep: 200,
        volume: 0.18,
        delay: 0.02),
    _SoundCue(
        from: 523, duration: 0.4, volume: 0.09, triangle: true, delay: 0.15),
  ],
  'krillion': [
    _SoundCue(from: 60, to: 40, duration: 1.2, volume: 0.34),
    _SoundCue(
        from: 784,
        duration: 0.7,
        volume: 0.15,
        triangle: true,
        lowpass: 3000,
        delay: 0.0),
    _SoundCue(
        from: 988,
        duration: 0.7,
        volume: 0.15,
        triangle: true,
        lowpass: 3000,
        delay: 0.13),
    _SoundCue(
        from: 1175,
        duration: 0.7,
        volume: 0.15,
        triangle: true,
        lowpass: 3000,
        delay: 0.26),
    _SoundCue(
        from: 1568,
        duration: 0.7,
        volume: 0.15,
        triangle: true,
        lowpass: 3000,
        delay: 0.39),
    _SoundCue(
        noise: true,
        duration: 1.4,
        lowpass: 2500,
        highpass: 1200,
        volume: 0.05,
        delay: 0.3),
  ],
  'miss': [
    _SoundCue(from: 220, to: 52, duration: 0.7, volume: 0.24),
    _SoundCue(noise: true, duration: 0.5, lowpass: 400, volume: 0.14, delay: 0.05),
  ],
  'tick': [
    _SoundCue(from: 880, duration: 0.07, volume: 0.16),
    _SoundCue(from: 880, duration: 0.05, volume: 0.06, delay: 0.12),
  ],
  'surface': [
    _SoundCue(
        noise: true, duration: 1.6, lowpass: 300, sweep: 3000, volume: 0.16),
    _SoundCue(from: 80, to: 600, duration: 1.5, volume: 0.08),
  ],
};

/// Pure-Dart WAV synthesizer for Krakion's retro ocean sound effects.
class SoundService {
  SoundService();

  bool muted = false;
  final Map<String, Uint8List> _cache = {};
  final List<AudioPlayer> _pool = [];
  int _poolIndex = 0;

  static const int _sampleRate = 22050;

  Future<void> playEvent(String name) async {
    if (muted) return;
    const aliases = {
      'plankton': 'small',
      'tooclever': 'small',
      'schooler': 'big',
      'rare': 'big',
      'deepcut': 'big',
      'descend': 'begin',
    };
    final key = aliases[name] ?? name;
    Uint8List? wav;
    if (key == 'blub') {
      final variation = 0.85 + Random().nextDouble() * 0.45;
      wav = _synthesize([
        _SoundCue(
          from: 260 * variation,
          to: 720 * variation,
          duration: 0.13,
          volume: 0.22,
          lowpass: 2200,
        ),
        const _SoundCue(
          noise: true,
          duration: 0.05,
          lowpass: 1800,
          highpass: 700,
          volume: 0.05,
        ),
      ]);
    } else {
      final cues = _kSoundCues[key];
      if (cues == null) return;
      wav = _cache.putIfAbsent(key, () => _synthesize(cues));
    }

    try {
      final player = _nextPlayer();
      await player.play(BytesSource(wav), volume: 0.75);
    } catch (_) {
      // Game remains playable if audio device is unavailable (e.g. headless tests).
    }
  }

  AudioPlayer _nextPlayer() {
    if (_pool.length < 6) {
      final p = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
      _pool.add(p);
      return p;
    }
    _poolIndex = (_poolIndex + 1) % _pool.length;
    return _pool[_poolIndex];
  }

  Uint8List _synthesize(List<_SoundCue> cues) {
    double maxEnd = 0;
    for (final c in cues) {
      final atk = c.attack ?? (c.noise ? 0.003 : 0.005);
      final end = c.delay + c.duration + atk + 0.05;
      if (end > maxEnd) maxEnd = end;
    }
    final totalSamples = max(1, (maxEnd * _sampleRate).ceil());
    final mix = Float64List(totalSamples);
    final rng = Random(42);

    for (final c in cues) {
      final atk = c.attack ?? (c.noise ? 0.003 : 0.005);
      final startSample = (c.delay * _sampleRate).round();
      final cueSamples = ((c.duration + atk + 0.02) * _sampleRate).ceil();
      double phase = 0;
      double lpState = 0;
      double hpState = 0;
      double prevIn = 0;

      for (var i = 0; i < cueSamples; i++) {
        final idx = startSample + i;
        if (idx >= totalSamples) break;
        final t = i / _sampleRate;

        double env;
        if (t < atk) {
          env = t / atk;
        } else {
          final decayT = (t - atk) / c.duration;
          env = decayT >= 1.0 ? 0.0 : pow(0.001, decayT).toDouble();
        }

        double sample;
        if (c.noise) {
          sample = rng.nextDouble() * 2.0 - 1.0;
        } else {
          final frac = (t / c.duration).clamp(0.0, 1.0);
          final freq = c.to != null
              ? c.from * pow(c.to! / c.from, frac)
              : c.from;
          phase += 2.0 * pi * freq / _sampleRate;
          if (c.triangle) {
            final p = (phase / (2.0 * pi)) % 1.0;
            sample = 1.0 - 4.0 * (p - 0.5).abs();
          } else {
            sample = sin(phase);
          }
        }

        if (c.lowpass != null || c.noise) {
          final frac = (t / c.duration).clamp(0.0, 1.0);
          final baseCut = c.lowpass ?? 1200.0;
          final cutoff = c.sweep != null
              ? baseCut * pow(c.sweep! / baseCut, frac)
              : baseCut;
          final rc = 1.0 / (2.0 * pi * cutoff);
          final dt = 1.0 / _sampleRate;
          final alpha = dt / (rc + dt);
          lpState = lpState + alpha * (sample - lpState);
          sample = lpState;
        }

        if (c.highpass != null) {
          final rc = 1.0 / (2.0 * pi * c.highpass!);
          final dt = 1.0 / _sampleRate;
          final alpha = rc / (rc + dt);
          hpState = alpha * (hpState + sample - prevIn);
          prevIn = sample;
          sample = hpState;
        }

        mix[idx] += sample * env * c.volume;
      }
    }

    return _encodeWav16BitMono(mix);
  }

  Uint8List _encodeWav16BitMono(Float64List samples) {
    final dataSize = samples.length * 2;
    final byteData = ByteData(44 + dataSize);
    // RIFF header
    byteData.setUint32(0, 0x52494646, Endian.big); // "RIFF"
    byteData.setUint32(4, 36 + dataSize, Endian.little);
    byteData.setUint32(8, 0x57415645, Endian.big); // "WAVE"
    // fmt chunk
    byteData.setUint32(12, 0x666d7420, Endian.big); // "fmt "
    byteData.setUint32(16, 16, Endian.little); // PCM
    byteData.setUint16(20, 1, Endian.little); // AudioFormat 1
    byteData.setUint16(22, 1, Endian.little); // Mono
    byteData.setUint32(24, _sampleRate, Endian.little);
    byteData.setUint32(28, _sampleRate * 2, Endian.little);
    byteData.setUint16(32, 2, Endian.little);
    byteData.setUint16(34, 16, Endian.little);
    // data chunk
    byteData.setUint32(36, 0x64617461, Endian.big); // "data"
    byteData.setUint32(40, dataSize, Endian.little);

    for (var i = 0; i < samples.length; i++) {
      final clamped = samples[i].clamp(-1.0, 1.0);
      byteData.setInt16(44 + i * 2, (clamped * 32767).round(), Endian.little);
    }
    return byteData.buffer.asUint8List();
  }

  void dispose() {
    for (final p in _pool) {
      p.dispose();
    }
    _pool.clear();
  }
}
