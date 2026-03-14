# 🧪 STORY VIEWER - TESTING GUIDE

**Status:** ✅ Ready to Test  
**Access:** Purple story icon button in bottom-right corner  
**Test Environment:** Chrome browser  

---

## 📱 HOW TO TEST

### Step 1: Find Test Button
Look for the **purple story icon (📖)** button in the bottom-right corner of the app.

### Step 2: Tap Button
- Opens **StoryViewerDemo** screen
- Shows 5 sample stories with avatars
- Displays feature checklist

### Step 3: Tap Any Story
- Click on any avatar circle to open the full-screen story viewer
- Story opens in immersive full-screen mode

---

## ✅ FEATURES TO VERIFY

### Visual Elements
- [ ] **Full-screen display** - No status bar, fills entire screen
- [ ] **Black background** - Professional dark UI
- [ ] **Progress bar** - White line at top animating for active story
- [ ] **Avatar + username** - Displayed in top-left with gradient overlay
- [ ] **Image displays** - Story media loads and fills screen

### Navigation
- [ ] **Tap right half** - Advances to next story (instant)
- [ ] **Tap left half** - Goes to previous story (instant)
- [ ] **Tap prevents previous on first story** - Can't go before first
- [ ] **Tap prevents next on last story** - Last story auto-closes

### Auto-Advance
- [ ] **5-second timer** - Story auto-advances after 5 seconds
- [ ] **Smooth animation** - Page transition is smooth (300ms)
- [ ] **Timer resets on tap** - Tapping restarts the timer
- [ ] **Last story closes** - Final story auto-closes when timer expires

### Close Functionality
- [ ] **Swipe down** - Dragging down closes the viewer
- [ ] **Return to demo** - Returns to demo screen after close
- [ ] **Clean closure** - No errors or memory issues

### Edge Cases
- [ ] **Single story** - Works with just 1 story (no auto-advance)
- [ ] **Many stories** - Works with 5+ stories smoothly
- [ ] **Rapid tapping** - Fast taps don't cause glitches
- [ ] **Broken image** - Shows error icon gracefully

---

## 🎯 TEST SCENARIOS

### Scenario 1: Normal Flow
1. Tap purple story button
2. Tap first story (sarah_adventure)
3. ✅ **Expected:** Viewer opens full-screen with image
4. Wait 5 seconds
5. ✅ **Expected:** Auto-advances to john_photography
6. Swipe down
7. ✅ **Expected:** Closes and returns to demo

### Scenario 2: Tap Navigation
1. Open story viewer on story 1
2. Tap right side 3 times rapidly
3. ✅ **Expected:** Advances through 3 stories smoothly
4. Tap left side 2 times
5. ✅ **Expected:** Goes back 2 stories

### Scenario 3: End of Stories
1. Open story viewer
2. Tap right side repeatedly until last story
3. Wait 5 seconds
4. ✅ **Expected:** Auto-closes viewer and returns to demo

### Scenario 4: Interrupt Timer
1. Open story viewer
2. Wait 3 seconds
3. Tap screen
4. ✅ **Expected:** Timer resets, story stays for another 5 seconds
5. Swipe down before timer expires
6. ✅ **Expected:** Closes viewer

### Scenario 5: Start from Middle
1. Open demo
2. Tap 3rd story (emily_travels)
3. ✅ **Expected:** Viewer opens on story 3, not story 1
4. Tap left side
5. ✅ **Expected:** Goes to story 2

---

## 📊 EXPECTED BEHAVIOR

| Action | Expected Result | Status |
|--------|-----------------|--------|
| Tap story | Viewer opens full-screen | ⏳ Test |
| Wait 5s | Auto-advance to next | ⏳ Test |
| Tap right side | Go to next story | ⏳ Test |
| Tap left side | Go to previous story | ⏳ Test |
| Swipe down | Close viewer | ⏳ Test |
| Last story timer | Auto-close viewer | ⏳ Test |
| Tap first story left | No action (can't go back) | ⏳ Test |
| Tap last story right | Auto-close (end reached) | ⏳ Test |
| Rapid taps | Smooth navigation | ⏳ Test |
| Broken image | Show error icon | ⏳ Test |

---

## 🐛 DEBUGGING

### Issue: Stories don't load
```
Check: Image URLs from Unsplash are accessible
Fix: Verify internet connection
```

### Issue: Progress bar doesn't animate
```
Check: isActive parameter is being passed correctly
Status: Should animate for current story only
```

### Issue: Auto-advance doesn't work
```
Check: Timer is being started in initState
Check: App is in foreground (not paused)
Check: Timer is 5 seconds (not 0)
```

### Issue: Swipe down doesn't close
```
Check: Vertical drag threshold > 10 pixels
Fix: Increase sensitivity if needed
```

### Issue: Tap navigation doesn't work
```
Check: GestureDetector is responding
Check: Width calculation for left/right (width/2)
```

---

## 📝 TEST RESULTS

After testing, mark results here:

| Feature | Passed | Issues |
|---------|--------|--------|
| Visual display | ⏳ | - |
| Tap navigation | ⏳ | - |
| Auto-advance | ⏳ | - |
| Swipe close | ⏳ | - |
| Edge cases | ⏳ | - |

---

## ✅ FINAL CHECKLIST

- [ ] All features working as expected
- [ ] No console errors
- [ ] No memory leaks
- [ ] Smooth animations
- [ ] Image loading works
- [ ] Timer accuracy good
- [ ] Lifecycle management proper
- [ ] Ready for production

---

## 🚀 NEXT STEPS

After testing passes:
1. Remove test button from MainScreen
2. Integrate story viewer into home feed
3. Add real stories from Supabase
4. Add video player support
5. Deploy to production

---

**Test Status:** Ready to begin ✅  
**Test Environment:** Chrome browser  
**Test Device:** Desktop  
**Expected Duration:** 10-15 minutes  

**Start testing now by tapping the purple story icon in the app!** 📖
