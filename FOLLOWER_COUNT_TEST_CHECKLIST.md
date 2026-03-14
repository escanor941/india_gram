# ✅ FOLLOWER COUNT FIX - TEST CHECKLIST

## 📋 Pre-Test Setup

- [ ] App is running with latest code
- [ ] You have pending follow requests in your notifications
- [ ] Another account that wants to follow you (private profile)

---

## 🧪 TEST 1: Approve Follow Request

### Expected Flow:
1. User requests to follow your private account → shows **"Pending"**
2. You see notification with ✅ Approve button
3. Click Approve
4. System counts followers in `followers` table (only `status = 'approved'`)
5. Updates `profiles` table with new count
6. Your follower count increases by 1

### Steps:
- [ ] Open **Notifications** tab
- [ ] Find follow request with ✅ button
- [ ] Click the ✅ button
- [ ] Check logs for messages:
  ```
  ✅ Approve result: ...
  📊 Followers count = X
  📊 Following count = Y
  🔄 Updating stats: followers=X, following=Y
  ✅ Stats updated in profiles table
  ```
- [ ] Go to **Profile** and verify follower count increased

### SQL Verification (optional):
```sql
-- In Supabase SQL Editor
SELECT COUNT(*) as approved_followers
FROM followers
WHERE following_id = 'YOUR_USER_ID'
  AND status = 'approved';

-- Check the count matches your profile UI
```

---

## 🧪 TEST 2: Reject Follow Request

### Expected Flow:
1. User requests to follow your private account
2. You click ❌ Reject button
3. Record deleted from `followers` table
4. Follower count recalculated (without this rejected request)
5. Stats updated in `profiles` table

### Steps:
- [ ] Open **Notifications** tab
- [ ] Find another follow request with ❌ button
- [ ] Click the ❌ button
- [ ] Check logs for messages:
  ```
  ✅ Reject result: ...
  📊 Followers count = X
  📊 Following count = Y
  🔄 Updating stats: followers=X, following=Y
  ✅ Stats updated in profiles table
  ```
- [ ] Verify follower count is correct

---

## 🧪 TEST 3: Verify Only APPROVED Count

### Expected Behavior:
- Pending requests should NOT increase your follower count
- Only `status = 'approved'` rows count

### Steps:
- [ ] Have someone send a follow request (status = 'pending')
- [ ] Check your profile - follower count should NOT increase
- [ ] Approve the request
- [ ] Check logs show count increased by 1
- [ ] Check profile - follower count now increased

### SQL Verification:
```sql
-- Pending requests (should NOT count)
SELECT COUNT(*) as pending
FROM followers
WHERE following_id = 'YOUR_USER_ID'
  AND status = 'pending';

-- Approved followers (SHOULD count)
SELECT COUNT(*) as approved
FROM followers
WHERE following_id = 'YOUR_USER_ID'
  AND status = 'approved';

-- Your profile should match APPROVED count
SELECT followers_count FROM profiles WHERE id = 'YOUR_USER_ID';
```

---

## ✅ SUCCESS CRITERIA

All these must be true:

| Check | Result |
|-------|--------|
| Approve request → logs show stats updated | ✅ |
| Reject request → logs show stats updated | ✅ |
| Follower count increases only when approved | ✅ |
| UI count matches database APPROVED count | ✅ |
| Pending requests don't affect count | ✅ |
| All queries use `status = 'approved'` | ✅ |

---

## 🔍 Debug Tips

If counts don't update:

1. **Check logs** - look for error messages starting with `❌`
   - If you see `❌ Error updating stats:` → database write issue

2. **Check if `loadFollowStats()` is called**
   - Should see logs after approve/reject
   - If missing → approve/reject logic not called

3. **Verify profiles table has count columns**
   ```sql
   SELECT followers_count, following_count FROM profiles LIMIT 1;
   ```

4. **Verify followers table has status column**
   ```sql
   SELECT DISTINCT status FROM followers;
   -- Should show: 'pending', 'approved'
   ```

---

## 📝 Code Locations

- **Count methods:** `lib/services/follow_service_v2.dart` (lines 195-225)
- **Refresh method:** `lib/services/follow_service_v2.dart` (lines 232-254)
- **Approve with refresh:** `lib/services/follow_service_v2.dart` (lines 145-162)
- **Reject with refresh:** `lib/services/follow_service_v2.dart` (lines 164-182)

---

## 🚀 Next Steps

After all tests pass:
1. ✅ Counts are accurate
2. ✅ Only approved followers count
3. ✅ Auto-refresh after approve/reject works
4. ✅ UI shows correct numbers

Optional: Enable realtime listener for instant updates (see advanced section)

---

**Status:** Ready for testing! 🎉
