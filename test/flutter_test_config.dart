import 'dart:async';

import 'package:subraventure_app/games/shared/teacher_audio_service.dart';
import 'package:subraventure_app/app_audio.dart';

import 'support/fake_teacher_player.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Widget tests stay independent of installed native plugins even after
  // real MP3 assets have been generated. Service tests inject their own player.
  TeacherAudioService.playerFactory = FakeTeacherPlayer.new;
  AppAudio.playerFactory = FakeTeacherPlayer.new;
  await testMain();
}
