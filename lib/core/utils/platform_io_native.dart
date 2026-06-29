import 'dart:io';

bool get isWeb => false;

bool get isIOS => Platform.isIOS;

bool get isAndroid => Platform.isAndroid;

bool fileExists(String path) {
  return File(path).existsSync();
}