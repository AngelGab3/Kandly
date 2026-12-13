import 'package:web/web.dart' as web;

bool isWebIpadUserAgent() {
  final nav = web.window.navigator;
  final ua = nav.userAgent.toLowerCase();
  if (ua.contains('ipad')) return true;
  // iPadOS Safari reports "Macintosh" with maxTouchPoints > 1.
  if (ua.contains('macintosh') && nav.maxTouchPoints > 1) return true;
  return false;
}
