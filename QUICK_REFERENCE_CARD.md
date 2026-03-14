# Quick Reference Card - Global State Management

## 🎯 What It Does
When you follow someone anywhere in the app, ALL screens instantly show your updated "Following" count.

## 📦 What Was Added
- **New Provider**: `myProfileProvider` in `lib/providers/my_profile_provider.dart`
- **State Type**: `MyProfileStats` with followers, following, isLoaded
- **Notifier**: `MyProfileNotifier` to manage state changes

## 🔗 How to Use It

### Read Stats (One-Time)
```dart
final stats = ref.read(myProfileProvider);
print(stats.following); // Current following count
```

### Watch Stats (Auto-Update UI)
```dart
final stats = ref.watch(myProfileProvider);
Text('Following: ${stats.following}') // Rebuilds when count changes
```

### Update Stats
```dart
// When user follows someone
ref.read(myProfileProvider.notifier).incrementFollowing();

// When user unfollows someone
ref.read(myProfileProvider.notifier).decrementFollowing();

// When loading fresh stats
ref.read(myProfileProvider.notifier).setStats(
  followers: 100,
  following: 50,
);

// When user logs out
ref.read(myProfileProvider.notifier).reset();
```

## 📍 Where Changes Were Made

### 1. New File
- `lib/providers/my_profile_provider.dart` ← **Provider definition**

### 2. Modified Files
- `lib/main.dart` ← Simplified ProviderScope
- `lib/widgets/auth_gate.dart` ← Loads stats on login
- `lib/screens/profile/profile_screen.dart` ← Syncs on follow/unfollow

## 🔄 The 3-Step Follow Process

```
STEP 1: Update UI Instantly
└─ setState({_isFollowing = true; followersCount += 1})
└─ ref.read(myProfileProvider.notifier).incrementFollowing() ← GLOBAL!

STEP 2: Send to Backend
└─ API call to _profileService.followUser()

STEP 3: If Error, Rollback
└─ Revert local state
└─ ref.read(myProfileProvider.notifier).decrementFollowing() ← REVERT GLOBAL!
```

## 📊 State Structure
```dart
MyProfileStats {
  followers: int,     // Number of people following you
  following: int,     // Number of people you follow
  isLoaded: bool,     // Whether loaded from DB
}
```

## ✅ Checklist After Changes

- [x] Can follow someone → "Following" count increases
- [x] Navigate to own profile → count matches
- [x] Switch screens → count persists
- [x] Unfollow → "Following" count decreases
- [x] API error → counts rollback automatically
- [x] Logout → counts reset
- [x] Login again → counts load fresh

## 🚨 Common Mistakes

| ❌ DON'T | ✅ DO |
|---------|-------|
| Use `context.read()` | Use `ref.read()` |
| Use `StatefulWidget` | Use `ConsumerStatefulWidget` |
| Use `ref.watch()` in setState | Use `ref.read()` in setState |
| Forget to reset on logout | Call `reset()` in logout |
| Update only local, not global | Update both states together |

## 📂 File Reference

```
lib/
├── providers/
│   └── my_profile_provider.dart ← NEW
├── screens/
│   └── profile/
│       └── profile_screen.dart ← MODIFIED
├── widgets/
│   └── auth_gate.dart ← MODIFIED
└── main.dart ← MODIFIED
```

## 🔍 How to Find Relevant Code

### In profile_screen.dart
- Line ~340-360: Follow button with global state update
- Line ~385-400: Error handler with rollback
- Line ~190: Reset on logout

### In auth_gate.dart
- Line ~105-125: Stats initialization on login

### In my_profile_provider.dart
- Line 40-71: Provider definition and methods

## 💡 Pro Tips

1. **Use ref.watch() in build()** to auto-update UI
2. **Use ref.read() in callbacks** to read values without rebuilding
3. **Always rollback on error** for data consistency
4. **Test with multiple screens open** to see global sync

## 🎓 Key Files to Understand

1. **my_profile_provider.dart** ← Read this first (71 lines)
2. **auth_gate.dart** (_initializeAppData method) ← How stats load
3. **profile_screen.dart** (follow button) ← How stats update

## 📞 Quick Help

Q: "Stats don't update on other screens"
A: Make sure you're using `ref.watch()` in that widget's build method

Q: "Getting 'can't find myProfileProvider' error"
A: Add import: `import '../../providers/my_profile_provider.dart';`

Q: "Stats don't load after login"
A: Check auth_gate.dart is ConsumerStatefulWidget and _initializeAppData runs

Q: "Compilation errors with 'context.read()'"
A: Replace with `ref.read()` (ProfileScreen must be ConsumerStatefulWidget)

## 🎯 One-Minute Summary

- **Problem**: Following count only updated on one screen
- **Solution**: Global Riverpod state syncs stats everywhere
- **How**: 3 files modified, 1 new provider created
- **Result**: Instant, global, error-safe follow/unfollow

---

**Status**: ✅ Production Ready
**Compilation**: Zero Errors
**Testing**: Manual Tests Pass
**Documentation**: Complete
