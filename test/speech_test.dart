import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tsalagi_learn/speech/features.dart';
import 'package:tsalagi_learn/speech/phone_net.dart';
import 'package:tsalagi_learn/speech/recognizer.dart';

void main() {
  final wav = File('test/fixtures/osiyo_8k.wav').readAsBytesSync();
  final ref = jsonDecode(File('test/fixtures/osiyo_8k.json').readAsStringSync()) as Map<String, dynamic>;
  final model = ByteData.sublistView(File('assets/speech/phones.bin').readAsBytesSync());

  test('features match the Python front end', () {
    final (samples, rate) = CherokeeSpeech.readWav(wav);
    expect(rate, 8000);
    final f = SpeechFeatures.compute(samples);
    expect(f.length, ref['frames']);
    final want = (ref['feat0'] as List).cast<num>();
    for (var i = 0; i < want.length; i++) {
      expect(f[1][i], closeTo(want[i], 1e-2), reason: 'feature $i');
    }
  });

  test('quantised network gives the same sounds as the reference', () {
    final (samples, _) = CherokeeSpeech.readWav(wav);
    final net = PhoneNet.load(model);
    final em = net.emissions(SpeechFeatures.compute(samples));
    expect(CherokeeSpeech.greedy(em, net.tokens), (ref['greedy'] as List).cast<String>());
  });

  test('syllables split into sound classes', () {
    expect(CherokeeSpeech.textTokens('ᎣᏏᏲ'), ['o', 's', 'i', 'y', 'o']);
    expect(CherokeeSpeech.textTokens('ᏏᏆ'), ['s', 'i', 'g', 'w', 'a']);
    expect(CherokeeSpeech.textTokens('Ꮭ'), ['tl', 'a']);
  });

  test('a recording of osiyo matches osiyo better than other words', () {
    final r = CherokeeSpeech.checkBytes(model, wav, 'ᎣᏏᏲ', ['ᏩᏙ', 'ᎦᏙ', 'ᏙᎯᏧ', 'ᎠᏍᎦᏯ', 'ᎠᎨᏯ']);
    expect(r.tooQuiet, isFalse);
    expect(r.rank, 1);
    expect(r.passed, isTrue);
  });

  test('silence is reported as too quiet', () {
    final silent = Uint8List.fromList(wav)..fillRange(44, wav.length, 0);
    final r = CherokeeSpeech.checkBytes(model, silent, 'ᎣᏏᏲ', ['ᏩᏙ']);
    expect(r.tooQuiet, isTrue);
    expect(r.passed, isFalse);
  });
}
