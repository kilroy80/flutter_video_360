import 'dart:ui_web' as ui_web;

String assetLocation(String key) => ui_web.assetManager.getAssetUrl(key);
