import 'dart:async';

import 'package:flutter/services.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/captured_photo.dart';
import '../../domain/services/shared_image_service.dart';

final class MethodChannelSharedImageService implements SharedImageService {
  MethodChannelSharedImageService() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'arrived') _arrivals.add(null);
    });
  }

  static const MethodChannel _channel = MethodChannel(
    'com.war2aty.app/shared_image',
  );

  final StreamController<void> _arrivals = StreamController<void>.broadcast();

  @override
  Stream<void> get arrivals => _arrivals.stream;

  @override
  Future<bool> isImageWaiting() async {
    try {
      return await _channel.invokeMethod<bool>('isWaiting') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<Result<CapturedPhoto?, AppFailure>> takeImage() async {
    try {
      final path = await _channel.invokeMethod<String>('take');
      return Ok(path == null ? null : CapturedPhoto(path));
    } on MissingPluginException {
      return const Ok(null);
    } on PlatformException {
      return const Err(ImageProcessingFailure());
    }
  }

  @override
  Future<void> returnToSender() async {
    try {
      await _channel.invokeMethod<bool>('returnToSender');
    } on MissingPluginException {
      return;
    } on PlatformException {
      return;
    }
  }
}
