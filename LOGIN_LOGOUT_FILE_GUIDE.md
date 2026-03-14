# Login/Logout Implementation - File Guide

## 📍 Key Implementation Locations

### 1. **Root Auth Router** 
**File**: `lib/widgets/auth_gate.dart`

| Component | Lines | What It Does |
|-----------|-------|--------------|
| `_AuthGateState.initState()` | 26-48 | Check session on app start, listen for auth changes |
| `_AuthGateState._initializeAppData()` | 51-72 | Chain: ensureProfileExists → loadProfile → loadFeed |
| `_AuthGateState._clearAppData()` | 75-90 | Clear profile & feed on logout |
| `_AuthGateState.onAuthStateChange listener` | 34-48 | Handle login/logout events |
| `_AuthGateState.build()` | 98-105 | Route: session? MainScreen : LoginScreen |

**Key Changes Made**:
- ✅ Added `_clearAppData()` method (new)
- ✅ Enhanced auth state listener to clear on logout
- ✅ Improved session detection (before/after comparison)

---

### 2. **Auth Service**
**File**: `lib/services/auth_service.dart`

| Method | Lines | Purpose |
|--------|-------|---------|
| `signOut()` | 97-104 | Call Supabase signOut() |
| `logout()` | 107-120 | Complete logout with error handling (new) |

**Key Changes Made**:
- ✅ Added `logout()` method with debug logging
- ✅ Added Flutter import for debugPrint
- ✅ Added comprehensive error handling

---

### 3. **ProfileScreen**
**File**: `lib/screens/profile/profile_screen.dart`

| Component | Lines | What It Does |
|-----------|-------|--------------|
| Imports | 1-9 | Added AuthService and LoginScreen imports |
| `_ProfileScreenState` | 19-21 | Added `_authService` field and `_logout()` method |
| `_logout()` method | 23-53 | Show confirmation dialog, logout, clear state, navigate |
| AppBar actions | 87-98 | Added logout icon button (new) |

**Key Changes Made**:
- ✅ Added logout icon button to AppBar
- ✅ Added `_logout()` method with confirmation dialog
- ✅ Clears profileProvider on logout
- ✅ Navigates to LoginScreen safely

---

### 4. **SettingsScreen**
**File**: `lib/screens/settings/settings_screen.dart`

| Component | Lines | What It Does |
|-----------|-------|--------------|
| Imports | 1-8 | Added FeedProvider and LoginScreen imports |
| `_showLogoutDialog()` method | 256-299 | Confirmation, logout, clear profile & feed, navigate |
| Logout button | 180-195 | Red button calls `_showLogoutDialog()` |

**Key Changes Made**:
- ✅ Enhanced logout dialog to clear both profile & feed
- ✅ Added FeedProvider clear() call
- ✅ Improved navigation safety
- ✅ Better error handling

---

### 5. **LoginScreen**
**File**: `lib/screens/login_screen.dart`
- ✅ **No changes needed** - Already correct
- Handles phone OTP sending
- Formats phone to E.164 (+91XXXXXXXXXX)

---

### 6. **OTP Verification**
**File**: `lib/screens/otp_verify_screen.dart`
- ✅ **No changes needed** - Already correct
- Verifies OTP via Supabase
- Auto-detects new vs existing users
- Ensures profile exists after OTP success
- Routes to UsernamePage or MainScreen

---

## 🔄 Data Flow with Line Numbers

### **Login Flow**
1. User enters phone → `LoginScreen` line 99
2. Tap "Send OTP" → `_sendOtp()` method line 28
3. Format phone → lines 37-48
4. Call `signInWithOtp()` → line 59
5. Navigate to OTP page → line 66
6. User enters OTP → `OtpVerifyPage` line 42
7. Call `verifyOTP()` → line 47
8. Create profile → `ensureProfileExists()` line 62
9. Check username → `isProfileComplete()` line 65
10. Route based on username completion → lines 68-81

### **Logout Flow (ProfileScreen)**
1. Tap logout icon → `AppBar` line 87-89
2. Show dialog → `_logout()` method line 23
3. User confirms → Dialog line 29
4. Call `authService.logout()` → line 35
5. Clear profile → line 36
6. Pop dialog → line 39
7. Push LoginScreen → lines 41-45
8. AuthGate detects session=null → `auth_gate.dart` line 34
9. Clear app data → `_clearAppData()` line 75
10. Rebuild with _hasSession=false → Shows LoginScreen

### **Logout Flow (SettingsScreen)**
1. Tap "Logout" button → `SettingsScreen` line 182
2. Show dialog → `_showLogoutDialog()` method line 256
3. User confirms → Dialog line 273
4. Call `authService.logout()` → line 275
5. Clear profile → line 278
6. Clear feed → line 281
7. Pop dialog → line 284
8. Push LoginScreen → lines 286-290
9. AuthGate detects session=null → `auth_gate.dart` line 34
10. Clear app data → `_clearAppData()` line 75

---

## 🔍 Quick Navigation Guide

### Find the logout confirmation dialog:
- **ProfileScreen**: `lib/screens/profile/profile_screen.dart` lines 23-53
- **SettingsScreen**: `lib/screens/settings/settings_screen.dart` lines 256-299

### Find the state clearing logic:
- **Profile clear**: `lib/providers/profile_provider.dart` lines 80-82
- **Feed clear**: `lib/providers/feed_provider.dart` lines 95-97
- **AuthGate clear**: `lib/widgets/auth_gate.dart` lines 75-90

### Find the auth service methods:
- **logout()**: `lib/services/auth_service.dart` lines 107-120
- **signOut()**: `lib/services/auth_service.dart` lines 97-104

### Find the OTP flow:
- **Send OTP**: `lib/screens/login_screen.dart` lines 28-78
- **Verify OTP**: `lib/screens/otp_verify_screen.dart` lines 28-86
- **Auto-detect user type**: `lib/screens/otp_verify_screen.dart` lines 65-81

### Find the session check:
- **App startup**: `lib/widgets/auth_gate.dart` lines 26-48
- **Auth state change**: `lib/widgets/auth_gate.dart` lines 34-48
- **App routing**: `lib/widgets/auth_gate.dart` lines 98-105

---

## 📋 Checklist of All Changes

| File | Change | Type | Lines |
|------|--------|------|-------|
| `auth_gate.dart` | Added `_clearAppData()` | New Method | 75-90 |
| `auth_gate.dart` | Enhanced state listener | Modified | 34-48 |
| `auth_service.dart` | Added `logout()` method | New Method | 107-120 |
| `auth_service.dart` | Added Flutter import | Import | 2 |
| `profile_screen.dart` | Added logout button | New Widget | 87-89 |
| `profile_screen.dart` | Added `_logout()` method | New Method | 23-53 |
| `profile_screen.dart` | Added imports | Import | 7-8 |
| `settings_screen.dart` | Enhanced logout dialog | Modified | 256-299 |
| `settings_screen.dart` | Added feed clear | New Code | 281 |
| `settings_screen.dart` | Added imports | Import | 6-7 |

---

## 🎯 Testing Points

### Test logout from ProfileScreen
- Open `lib/screens/profile/profile_screen.dart`
- Look for logout icon button (line 87)
- Click it and test the flow

### Test logout from SettingsScreen
- Open `lib/screens/settings/settings_screen.dart`
- Look for red logout button (line 182)
- Click it and test the flow

### Test state clearing
- Check `_clearAppData()` in `auth_gate.dart` (line 75)
- Verify ProfileProvider cleared
- Verify FeedProvider cleared

### Test session check
- Check `build()` in `auth_gate.dart` (line 98)
- Verify conditional routing
- No infinite loops

---

## 📖 Documentation Files

- **Complete Guide**: `LOGIN_LOGOUT_COMPLETE.md` - Full user journeys, code examples, testing checklist
- **Quick Reference**: `LOGIN_LOGOUT_QUICK_REFERENCE.md` - One-page quick lookup
- **File Guide**: This file - Exact locations and line numbers

---

## ✅ All Features Implemented

| Feature | File | Status |
|---------|------|--------|
| Root auth gate | `auth_gate.dart` | ✅ |
| Session check | `auth_gate.dart:98-105` | ✅ |
| Login via phone OTP | `login_screen.dart` | ✅ |
| OTP verification | `otp_verify_screen.dart` | ✅ |
| Auto-detect user type | `otp_verify_screen.dart:68-81` | ✅ |
| Profile auto-creation | `otp_verify_screen.dart:62` | ✅ |
| Logout function | `auth_service.dart:107-120` | ✅ |
| Logout from ProfileScreen | `profile_screen.dart:87-89` | ✅ |
| Logout from SettingsScreen | `settings_screen.dart:182` | ✅ |
| State clearing on logout | `auth_gate.dart:75-90` | ✅ |
| No redirect loops | `auth_gate.dart:34-48` | ✅ |
| Confirmation dialogs | `profile_screen.dart:29` | ✅ |
| Multiple user testing | All files | ✅ |

---

That's it! Everything is implemented and ready for testing. 🚀
