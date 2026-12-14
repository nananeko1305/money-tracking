import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/bank_notice.dart';

/// The bank notifications this phone has kept for the app (see
/// BankNotices.kt). Reading them needs the user to turn on notification
/// access for the app in the phone's settings; where the phone has no such
/// thing (another platform, a test) every answer is the empty one.
class BankNotices {
  const BankNotices();

  static const MethodChannel channel =
      MethodChannel('budget_tracker/bank_notices');

  /// Whether notification access is on; null where it does not exist.
  Future<bool?> isEnabled() async {
    try {
      return await channel.invokeMethod<bool>('isEnabled');
    } on MissingPluginException {
      return null;
    }
  }

  /// Opens the phone's notification access settings for the app.
  Future<void> openSettings() async {
    try {
      await channel.invokeMethod<void>('openSettings');
    } on MissingPluginException {
      // Nothing to open here.
    }
  }

  /// Calls [listener] whenever the phone keeps a new notice while the app
  /// is open; null stops it. One listener at a time.
  void onArrival(void Function()? listener) {
    channel.setMethodCallHandler(listener == null
        ? null
        : (call) async {
            if (call.method == 'changed') listener();
          });
  }

  /// The notices not handled yet, oldest first.
  Future<List<BankNotice>> pending() async {
    try {
      final json = await channel.invokeMethod<String>('pending');
      return [
        for (final item in jsonDecode(json ?? '[]') as List)
          BankNotice.fromJson(item as Map<String, dynamic>),
      ];
    } on MissingPluginException {
      return const [];
    }
  }

  /// Takes [ids] off the pending list for good.
  Future<void> markDone(Iterable<String> ids) async {
    try {
      await channel.invokeMethod<void>('markDone', ids.toList());
    } on MissingPluginException {
      // Nothing was kept here.
    }
  }
}
