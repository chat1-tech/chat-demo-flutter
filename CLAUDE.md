# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a demo Flutter application showcasing Tencent Cloud Chat UIKit V2 integration. It's a modular chat application with support for conversations, contacts, messaging, and various chat features across multiple platforms (iOS, Android, Windows, macOS).

## Environment Requirements

- **Flutter**: 3.24.0 or later (currently developed with 3.35.3)
- **Dart SDK**: >=3.1.0 <4.0.0
- **Android**: API 24+, compileSdkVersion 36, Java 17
- **iOS**: Xcode 11.0+
- **Windows/macOS**: Desktop support enabled

## Essential Commands

### Development

```bash
# Clean and rebuild (recommended after dependency changes)
flutter clean && flutter pub get

# Run the app
flutter run

# Run on specific device
flutter run -d <device-id>

# Build for Android
flutter build apk

# Build for iOS
flutter build ios

# Analyze code
flutter analyze
```

### Dependency Management

```bash
# Get dependencies
flutter pub get

# Upgrade dependencies (check pubspec.yaml version compatibility)
flutter pub upgrade
```

**Important**: If running on Flutter 3.24 or 3.27, modify `extended_text` version in `dependency_overrides` section of pubspec.yaml to `^14.0.0`.

## Configuration

### Initial Setup

1. **SDK Configuration** (`lib/config.dart`):

   - Set `sdkAppID` - Your Tencent Cloud Chat app ID
   - Set `key` - Your secret key for generating UserSig
   - These are required for the app to authenticate and connect to Tencent Cloud services

2. **Login**: The app uses development mode UserSig generation (`lib/login/GenerateUserSig.dart`). For production, generate UserSig server-side.

### Push Notification Setup

The app supports multiple push notification providers (configured in `android/app/build.gradle`):

- Huawei HMS
- Xiaomi
- OPPO
- Vivo
- Honor
- Meizu
- FCM (Firebase Cloud Messaging)

Push notifications are registered in `main.dart:_initPush()` with `apnsCertificateID: 40628`.

## Architecture

### Entry Point & Initialization Flow

**main.dart** is the entry point:

1. Platform detection (web/desktop vs mobile)
2. Window configuration for desktop platforms
3. `MyHomePage` manages login state and app initialization
4. After login: `_initTencentCloudChat()` initializes UIKit with SDK, components, plugins, and callbacks

### Core Components

The app uses Tencent Cloud Chat's modular component system:

1. **Conversation** (`TencentCloudChatConversationManager`) - Chat list
2. **Message** (`TencentCloudChatMessageManager`) - Message display and interaction
3. **Contact** (`TencentCloudChatContactManager`) - Contact management

Components are registered in `main.dart:_initTencentCloudChat()` via `usedComponentsRegister`.

### Plugin Architecture

Plugins extend functionality and are registered during initialization:

- **textTranslate** - Message translation
- **soundToText** - Voice-to-text conversion
- **messageReaction** - Message reactions (emoji responses)
- **sticker** - Sticker support

Plugins are initialized in `main.dart` under the `plugins` parameter.

### Navigation & Routing

- **TencentCloudChatRouter**: Central routing system for all UI components
- **TencentCloudChatRouteNames**: Predefined route name constants
- Custom routes can be registered (see `main.dart:255-258` for StartC2CChat override example)
- Desktop uses `desktopAppLayoutKey` global key to access navigation methods

### State Management

- Uses Flutter's built-in `setState()` for local state
- `TencentCloudChatState<T>` base class for UIKit-aware stateful widgets
- Conversation state managed via `TencentCloudChat.instance.dataInstance.conversation`
- SDK listeners (`V2TimConversationListener`, `V2TimSDKListener`) for real-time updates

### Layout Strategy

**Platform-specific layouts** via `TencentCloudChatState`:

- `mobileBuilder()` - Bottom navigation with 3 tabs (Chats, Contacts, Settings)
- `desktopBuilder()` - Side navigation with expanded content area (`TencentCloudChatDemoDesktopAppLayout`)
- `defaultBuilder()` - Fallback

Desktop layout (`lib/desktop/app_layout.dart`):

- 64px left sidebar for navigation
- IndexedStack for page switching
- Global key (`desktopAppLayoutKey`) allows external navigation control

### Custom Implementations

**CustomConversationWithSearch** (`lib/custom_conversation_with_search.dart`):

- Custom conversation list with search functionality
- Demonstrates conversation listener setup
- Custom avatar builder with rounded square style
- Real-time conversation updates via `V2TimConversationListener`

**CustomStartC2CChat** (`lib/widgets/custom_start_c2c_chat.dart`):

- Overrides default "Start C2C Chat" widget
- Shows how to customize UIKit components
- Fix the cancel button on start C2C chart page

### Configuration & Event Handling

All configuration happens in `_initTencentCloudChat()`:

- **componentConfigs**: Global UI configurations (e.g., `messageConfig` for markdown, read receipts)
- **componentBuilders**: Custom UI builders (e.g., `messageNoChatBuilder`)
- **componentEventHandlers**: Custom event handlers (e.g., `onTapContactItem`, `onTapLink`)

### Callbacks & Lifecycle

- **onKickedOffline / onUserSigExpired**: Triggers `_resetSampleApp()` to logout and return to login screen
- **onTencentCloudChatUIKitUserNotificationEvent**: Shows alerts for UIKit events
- **onTencentCloudChatSDKFailedCallback**: Handles SDK API failures

## Key Files

- `lib/main.dart` - App entry, initialization, and platform-specific layouts
- `lib/config.dart` - SDK credentials (sdkAppID, key)
- `lib/login/login.dart` - Login UI and UserSig generation
- `lib/custom_conversation_with_search.dart` - Custom conversation list with search
- `lib/desktop/app_layout.dart` - Desktop-specific layout
- `lib/setting/tencent_cloud_chat_settings.dart` - Settings page
- `android/app/build.gradle` - Android build configuration and push dependencies

## Common Patterns

### Adding a Custom Component Builder

```dart
componentBuilders: TencentCloudChatComponentBuilders(
  messageBuilder: TencentCloudChatMessageBuilders(
    messageNoChatBuilder: () => YourCustomWidget(),
  ),
)
```

### Registering a Custom Route

```dart
TencentCloudChatRouter().registerRouter(
  routeName: TencentCloudChatRouteNames.yourRoute,
  builder: (context) => YourCustomWidget(),
);
```

### Navigating to Chat (Desktop)

```dart
desktopAppLayoutKey.currentState?.navigateToChat(
  userID: 'user123',
  groupID: null,
);
```

### Listening to Conversation Changes

```dart
V2TimConversationListener(
  onConversationChanged: (conversationList) { /* update UI */ },
  onNewConversation: (conversationList) { /* handle new */ },
  onConversationDeleted: (conversationIDList) { /* handle delete */ },
);
```

## Platform-Specific Notes

### Android

- Uses AndroidX and Multidex
- Requires Google Services (FCM) and Huawei AG Connect plugins
- Signing config references `keystore_tuikit.jks`
- Push notification placeholders in `build.gradle` defaultConfig

### iOS

- Native splash screen configured via `flutter_native_splash`
- Push notification capabilities must be configured in Xcode

### Desktop (Windows/macOS)

- Uses `bitsdojo_window` for custom window controls
- Window size: 1300x830 (initial), 1100x630 (minimum)
- Desktop-specific title bar on Windows only

## Troubleshooting

### Compilation Issues

- If build fails after Flutter upgrade, check `pubspec.yaml` dependency versions table in README
- Run `flutter clean && flutter pub get`
- Check `extended_text` version compatibility with your Flutter version

### Login Issues

- Ensure `sdkAppID` and `key` are set in `lib/config.dart`
- UserSig expires after 7 days (development mode)

### UIKit Initialization

- Components must be registered before use via `usedComponentsRegister`
- Plugins require initialization with proper context/data
- Custom routes should be registered after UIKit initialization
