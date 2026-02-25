import 'package:equatable/equatable.dart';

/// Represents an installed app that can be blocked.
class BlockedAppEntity extends Equatable {
  final String packageName;   // e.g., com.instagram.android
  final String appName;       // e.g., Instagram
  final String? iconBase64;   // App icon encoded as base64 for local storage
  final AppCategory category;
  final bool isBlocked;
  final DateTime? blockedSince;

  const BlockedAppEntity({
    required this.packageName,
    required this.appName,
    this.iconBase64,
    required this.category,
    this.isBlocked = false,
    this.blockedSince,
  });

  BlockedAppEntity copyWith({
    bool? isBlocked,
    DateTime? blockedSince,
  }) {
    return BlockedAppEntity(
      packageName: packageName,
      appName: appName,
      iconBase64: iconBase64,
      category: category,
      isBlocked: isBlocked ?? this.isBlocked,
      blockedSince: blockedSince ?? this.blockedSince,
    );
  }

  @override
  List<Object?> get props => [packageName, appName, category, isBlocked, blockedSince];
}

/// App categories for grouping in the selection UI.
enum AppCategory {
  socialMedia,
  messaging,
  entertainment,
  gaming,
  news,
  shopping,
  productivity,
  other;

  String get displayName {
    switch (this) {
      case AppCategory.socialMedia: return 'Social Media';
      case AppCategory.messaging: return 'Messaging';
      case AppCategory.entertainment: return 'Entertainment';
      case AppCategory.gaming: return 'Gaming';
      case AppCategory.news: return 'News';
      case AppCategory.shopping: return 'Shopping';
      case AppCategory.productivity: return 'Productivity';
      case AppCategory.other: return 'Other';
    }
  }

  /// Guess category from package name heuristics.
  static AppCategory fromPackageName(String packageName) {
    final p = packageName.toLowerCase();

    if (p.contains('instagram') || p.contains('twitter') || p.contains('tiktok') ||
        p.contains('snapchat') || p.contains('facebook') || p.contains('linkedin') ||
        p.contains('reddit') || p.contains('pinterest') || p.contains('tumblr')) {
      return AppCategory.socialMedia;
    }
    if (p.contains('whatsapp') || p.contains('telegram') || p.contains('messenger') ||
        p.contains('signal') || p.contains('discord') || p.contains('slack')) {
      return AppCategory.messaging;
    }
    if (p.contains('youtube') || p.contains('netflix') || p.contains('twitch') ||
        p.contains('spotify') || p.contains('hulu') || p.contains('disney')) {
      return AppCategory.entertainment;
    }
    if (p.contains('game') || p.contains('games') || p.contains('play')) {
      return AppCategory.gaming;
    }
    if (p.contains('news') || p.contains('cnn') || p.contains('bbc') || p.contains('nytimes')) {
      return AppCategory.news;
    }
    if (p.contains('amazon') || p.contains('ebay') || p.contains('shop') || p.contains('etsy')) {
      return AppCategory.shopping;
    }

    return AppCategory.other;
  }
}
