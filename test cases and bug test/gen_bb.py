import openpyxl
from openpyxl.styles import PatternFill, Font, Alignment, Border, Side
from openpyxl.utils import get_column_letter

OUT_PATH = r"C:\Flutter_Projects\bantay_bill\test cases and bug test\BantayBill_QA_Document.xlsx"

CLR = {
    "header_bg": "1F4E79",
    "header_fg": "FFFFFF",
    "s1": "D6E4F0",
    "s2": "D5E8D4",
    "s3": "FFF2CC",
    "s4": "FCE4D6",
    "s5": "EAD1DC",
    "pass": "C6EFCE",
    "fail": "FFC7CE",
    "blocker": "FF0000",
    "critical": "FF7800",
    "major": "FFEB9C",
    "minor": "C6EFCE",
    "open": "FFC7CE",
    "fixed": "C6EFCE",
    "retest": "FFEB9C",
    "closed": "DDEBF7",
}

def fill(hex_color):
    return PatternFill("solid", fgColor=hex_color)

def thin_border():
    s = Side(style="thin")
    return Border(left=s, right=s, top=s, bottom=s)

SPRINT_FILL = {
    "Sprint 1": fill(CLR["s1"]),
    "Sprint 2": fill(CLR["s2"]),
    "Sprint 3": fill(CLR["s3"]),
    "Sprint 4": fill(CLR["s4"]),
    "Sprint 5": fill(CLR["s5"]),
}

STATUS_FILL_TC = {
    "Pass": fill(CLR["pass"]),
    "Fail": fill(CLR["fail"]),
}

STATUS_FILL_BUG = {
    "Open":   fill(CLR["open"]),
    "Fixed":  fill(CLR["fixed"]),
    "Retest": fill(CLR["retest"]),
    "Closed": fill(CLR["closed"]),
}

SEV_FILL = {
    "Blocker":  fill(CLR["blocker"]),
    "Critical": fill(CLR["critical"]),
    "Major":    fill(CLR["major"]),
    "Minor":    fill(CLR["minor"]),
}

TC_HEADERS = [
    "TC ID", "Sprint", "Module", "Test Scenario",
    "Test Steps", "Expected Result", "Actual Result",
    "Status", "Priority", "Remarks"
]

TEST_CASES = [
    ("TC-001","Sprint 1","Authentication","User Registration with valid credentials",
     "1. Open app\n2. Tap Register\n3. Enter valid name, email, password\n4. Tap Submit",
     "Account created; user redirected to dashboard","","Pass","High",""),
    ("TC-002","Sprint 1","Authentication","User Registration with duplicate email",
     "1. Open app\n2. Tap Register\n3. Enter already-registered email\n4. Tap Submit",
     "Error shown: email already in use","","Pass","High",""),
    ("TC-003","Sprint 1","Authentication","User Registration with empty fields",
     "1. Open app\n2. Tap Register\n3. Leave all fields blank\n4. Tap Submit",
     "Validation errors shown for all required fields","","Pass","Medium",""),
    ("TC-004","Sprint 1","Authentication","Login with valid credentials",
     "1. Open app\n2. Enter registered email & password\n3. Tap Login",
     "User logged in; dashboard displayed","","Pass","High",""),
    ("TC-005","Sprint 1","Authentication","Login with wrong password",
     "1. Open app\n2. Enter registered email and wrong password\n3. Tap Login",
     "Error: invalid credentials","","Pass","High",""),
    ("TC-006","Sprint 1","Authentication","Login with unregistered email",
     "1. Open app\n2. Enter unregistered email\n3. Tap Login",
     "Error: no account found","","Pass","High",""),
    ("TC-007","Sprint 1","Authentication","Forgot Password flow",
     "1. Tap Forgot Password\n2. Enter registered email\n3. Tap Send Reset Link",
     "Reset email sent confirmation shown","","Pass","High",""),
    ("TC-008","Sprint 1","Authentication","Forgot Password with unregistered email",
     "1. Tap Forgot Password\n2. Enter unregistered email\n3. Tap Send Reset Link",
     "Error: email not found","","Pass","Medium",""),
    ("TC-009","Sprint 1","Authentication","Google Sign-In",
     "1. Tap Sign in with Google\n2. Select Google account\n3. Authorize",
     "User logged in via Google; dashboard displayed","","Pass","High",""),
    ("TC-010","Sprint 1","Authentication","Logout",
     "1. Log in\n2. Go to Profile\n3. Tap Logout",
     "User logged out; login screen shown","","Pass","High",""),
    ("TC-011","Sprint 1","Onboarding","Splash screen displays correctly",
     "1. Launch app cold",
     "Logo and app name shown; auto-navigate after timeout","","Pass","Low",""),
    ("TC-012","Sprint 1","Onboarding","Language selection on first launch",
     "1. Launch app fresh install\n2. Language selector appears\n3. Choose Filipino",
     "UI switches to Filipino strings","","Pass","Medium",""),
    ("TC-013","Sprint 1","Onboarding","Language selection - English",
     "1. Launch app fresh install\n2. Language selector appears\n3. Choose English",
     "UI switches to English strings","","Pass","Medium",""),
    ("TC-014","Sprint 1","Onboarding","Session persists after app restart",
     "1. Log in\n2. Close app\n3. Re-open app",
     "User remains logged in","","Pass","High",""),
    ("TC-015","Sprint 1","Onboarding","Dark mode toggle persists",
     "1. Open Settings\n2. Toggle Dark Mode on\n3. Restart app",
     "Dark mode still active after restart","","Pass","Low",""),
    ("TC-016","Sprint 2","Properties","Add new property with all valid fields",
     "1. Tap Properties\n2. Tap Add\n3. Enter property name, address, type\n4. Save",
     "Property saved and appears in list","","Pass","High",""),
    ("TC-017","Sprint 2","Properties","Add property with empty name",
     "1. Tap Properties > Add\n2. Leave name blank\n3. Save",
     "Validation error: name required","","Pass","Medium",""),
    ("TC-018","Sprint 2","Properties","Edit existing property",
     "1. Tap existing property\n2. Edit name\n3. Save",
     "Updated name reflected in list","","Pass","High",""),
    ("TC-019","Sprint 2","Properties","Delete property",
     "1. Long-press property\n2. Tap Delete\n3. Confirm",
     "Property removed from list","","Pass","High",""),
    ("TC-020","Sprint 2","Properties","Multiple properties displayed correctly",
     "1. Add 3 properties\n2. Open Properties screen",
     "All 3 properties listed with correct names","","Pass","Medium",""),
    ("TC-021","Sprint 2","Meter Reading","Add manual meter reading",
     "1. Select property\n2. Tap Add Reading\n3. Enter reading value & date\n4. Save",
     "Reading saved; consumption calculated","","Pass","High",""),
    ("TC-022","Sprint 2","Meter Reading","Add reading via camera OCR",
     "1. Select property > Add Reading\n2. Tap camera icon\n3. Point at meter\n4. OCR result auto-filled\n5. Save",
     "Reading captured and saved","","Pass","High",""),
    ("TC-023","Sprint 2","Meter Reading","Camera OCR with blurry image",
     "1. Tap camera icon\n2. Hold shaky/blurry phone in front of meter",
     "App shows retry prompt or manual entry fallback","","Pass","Medium",""),
    ("TC-024","Sprint 2","Meter Reading","Edit existing meter reading",
     "1. Open reading history\n2. Select reading\n3. Edit value\n4. Save",
     "Reading updated; consumption recalculated","","Pass","High",""),
    ("TC-025","Sprint 2","Meter Reading","Delete meter reading",
     "1. Open reading history\n2. Long-press reading\n3. Delete",
     "Reading removed; list updated","","Pass","Medium",""),
    ("TC-026","Sprint 2","Meter Reading","Consumption history chart displays",
     "1. Add multiple readings\n2. Open history chart",
     "Bar/line chart shows monthly consumption trend","","Pass","Medium",""),
    ("TC-027","Sprint 2","Meter Reading","Reading value cannot be lower than previous",
     "1. Add reading lower than last reading",
     "Validation error: reading must be >= previous","","Pass","High",""),
    ("TC-028","Sprint 2","Meter Reading","Export reading history to CSV",
     "1. Open reading history\n2. Tap Export",
     "CSV file generated and share sheet appears","","Pass","Low",""),
    ("TC-029","Sprint 2","Utility Rates","View default utility rates",
     "1. Open Utility Rates screen",
     "Default rates shown per kWh, cubic meter, etc.","","Pass","Medium",""),
    ("TC-030","Sprint 2","Utility Rates","Update utility rate",
     "1. Open Utility Rates\n2. Edit rate value\n3. Save",
     "New rate saved; bill calculation uses updated rate","","Pass","High",""),
    ("TC-031","Sprint 3","Bill Calculation","Bill computed correctly for electricity",
     "1. Enter reading\n2. Set kWh rate\n3. View bill",
     "Bill = consumption * rate (within 0.01 tolerance)","","Pass","High",""),
    ("TC-032","Sprint 3","Bill Calculation","Bill computed correctly for water",
     "1. Enter water reading\n2. Set rate\n3. View bill",
     "Correct bill amount shown","","Pass","High",""),
    ("TC-033","Sprint 3","Bill Calculation","Bill includes fixed charges",
     "1. Set fixed charge in rates\n2. Add reading",
     "Fixed charge added to computed bill","","Pass","High",""),
    ("TC-034","Sprint 3","Bill Calculation","Bill with zero consumption",
     "1. Enter same reading as previous",
     "Bill shows fixed charges only; consumption = 0","","Pass","Medium",""),
    ("TC-035","Sprint 3","Bill Calculation","Bill history list",
     "1. Generate bills for 3 months\n2. Open Bill History",
     "All 3 months listed with correct amounts","","Pass","Medium",""),
    ("TC-036","Sprint 3","Budget","Set monthly budget",
     "1. Open Budget screen\n2. Enter budget amount\n3. Save",
     "Budget saved and displayed","","Pass","High",""),
    ("TC-037","Sprint 3","Budget","Budget vs actual bill comparison",
     "1. Set budget\n2. Generate bill",
     "Progress bar / indicator shows budget usage","","Pass","High",""),
    ("TC-038","Sprint 3","Budget","Over-budget alert",
     "1. Set low budget\n2. Generate high bill",
     "Over-budget warning shown","","Pass","High",""),
    ("TC-039","Sprint 3","Budget","Budget history for past months",
     "1. Set budget for 3 months\n2. Open Budget History",
     "Past budgets and actuals listed correctly","","Pass","Medium",""),
    ("TC-040","Sprint 3","Budget","Edit budget amount",
     "1. Open Budget\n2. Edit amount\n3. Save",
     "Updated budget shown","","Pass","Medium",""),
    ("TC-041","Sprint 3","Budget","Budget with zero value",
     "1. Enter 0 as budget\n2. Save",
     "Validation error or warning: budget must be > 0","","Pass","Medium",""),
    ("TC-042","Sprint 3","Bill Calculation","Multi-property bill summary",
     "1. Add readings for 2 properties\n2. Open Dashboard",
     "Dashboard shows combined or per-property totals","","Pass","High",""),
    ("TC-043","Sprint 3","Bill Calculation","Bill calculation with tiered rates",
     "1. Configure tiered rate\n2. Enter high consumption reading",
     "Bill applies correct tier rate brackets","","Pass","High",""),
    ("TC-044","Sprint 3","Bill Calculation","Negative reading value rejected",
     "1. Enter negative number as reading",
     "Validation error shown","","Pass","High",""),
    ("TC-045","Sprint 3","Bill Calculation","Currency format displayed correctly",
     "1. Generate bill",
     "Amount shows PHP symbol and 2 decimal places","","Pass","Low",""),
    ("TC-046","Sprint 4","Reminders","Create bill reminder",
     "1. Open Reminders\n2. Tap Add\n3. Set title, date, time\n4. Save",
     "Reminder saved and shown in list","","Pass","High",""),
    ("TC-047","Sprint 4","Reminders","Edit reminder",
     "1. Open reminder\n2. Change date\n3. Save",
     "Updated reminder reflected in list","","Pass","Medium",""),
    ("TC-048","Sprint 4","Reminders","Delete reminder",
     "1. Long-press reminder\n2. Tap Delete",
     "Reminder removed","","Pass","Medium",""),
    ("TC-049","Sprint 4","Reminders","Reminder notification fires at set time",
     "1. Create reminder 1 minute ahead\n2. Wait",
     "Push notification received at set time","","Pass","High",""),
    ("TC-050","Sprint 4","Reminders","Reminder with past date",
     "1. Set reminder date in the past\n2. Save",
     "Validation error: date must be in future","","Pass","Medium",""),
    ("TC-051","Sprint 4","Reminders","Multiple reminders sorted by date",
     "1. Add 3 reminders with different dates",
     "Reminders listed in chronological order","","Pass","Low",""),
    ("TC-052","Sprint 4","Reminders","Snooze reminder notification",
     "1. Receive notification\n2. Tap Snooze",
     "Notification re-fires after snooze period","","Pass","Low",""),
    ("TC-053","Sprint 4","Notifications","Notification permission request on first run",
     "1. Fresh install\n2. Open app",
     "OS permission dialog shown","","Pass","High",""),
    ("TC-054","Sprint 4","Notifications","Notification received when app is in background",
     "1. Create reminder\n2. Minimize app\n3. Wait for trigger time",
     "Notification appears in status bar","","Pass","High",""),
    ("TC-055","Sprint 4","Notifications","Tapping notification opens correct screen",
     "1. Receive notification\n2. Tap it",
     "App opens to Reminders screen","","Pass","High",""),
    ("TC-056","Sprint 4","Reminders","Recurring monthly reminder",
     "1. Create reminder with monthly recurrence",
     "Reminder repeats on same day each month","","Pass","Medium",""),
    ("TC-057","Sprint 4","Reminders","Reminder title character limit",
     "1. Enter 256-char title",
     "Input truncated or error shown at limit","","Pass","Low",""),
    ("TC-058","Sprint 4","Dashboard","Dashboard loads within 3 seconds",
     "1. Log in\n2. Measure dashboard load time",
     "Dashboard fully loaded in < 3s","","Pass","Medium",""),
    ("TC-059","Sprint 4","Dashboard","Dashboard shows latest reading per property",
     "1. Add readings for 2 properties\n2. Open Dashboard",
     "Latest reading per property shown","","Pass","High",""),
    ("TC-060","Sprint 4","Dashboard","Dashboard empty state for new user",
     "1. Log in as new user with no data",
     "Empty-state illustration and prompt shown","","Pass","Low",""),
    ("TC-061","Sprint 5","Profile","View profile information",
     "1. Open Profile screen",
     "Name and email displayed correctly","","Pass","Medium",""),
    ("TC-062","Sprint 5","Profile","Edit profile name",
     "1. Open Profile\n2. Tap Edit\n3. Change name\n4. Save",
     "Updated name shown","","Pass","Medium",""),
    ("TC-063","Sprint 5","Profile","Upload profile photo",
     "1. Open Profile\n2. Tap photo\n3. Choose from gallery",
     "Photo uploaded and shown in profile","","Pass","Low",""),
    ("TC-064","Sprint 5","Profile","Change password",
     "1. Open Profile > Security\n2. Enter current & new password\n3. Save",
     "Password changed; forced re-login","","Pass","High",""),
    ("TC-065","Sprint 5","Profile","Change password with wrong current password",
     "1. Open Profile > Security\n2. Enter wrong current password",
     "Error: current password incorrect","","Pass","High",""),
    ("TC-066","Sprint 5","Profile","Delete account",
     "1. Open Profile > Settings\n2. Tap Delete Account\n3. Confirm",
     "Account deleted; user redirected to login","","Pass","High",""),
    ("TC-067","Sprint 5","Tips","Energy saving tips list displayed",
     "1. Open Tips screen",
     "List of tips shown with icons and text","","Pass","Low",""),
    ("TC-068","Sprint 5","Tips","Tips localized in Filipino",
     "1. Set language to Filipino\n2. Open Tips",
     "Tips displayed in Filipino","","Pass","Medium",""),
    ("TC-069","Sprint 5","Tips","Tip detail view",
     "1. Tap a tip",
     "Detail page shows full tip content","","Pass","Low",""),
    ("TC-070","Sprint 5","Tips","Tips refresh / pull to refresh",
     "1. Open Tips\n2. Pull down to refresh",
     "Tips list reloaded","","Pass","Low",""),
    ("TC-071","Sprint 5","Localization","Switch language to Filipino at runtime",
     "1. Open Settings\n2. Change language to Filipino",
     "All UI strings switch to Filipino without restart","","Pass","High",""),
    ("TC-072","Sprint 5","Localization","Switch language back to English",
     "1. Open Settings\n2. Change language to English",
     "All UI strings switch to English","","Pass","High",""),
    ("TC-073","Sprint 5","Localization","Date format respects locale",
     "1. Set locale\n2. View dates in app",
     "Dates formatted per locale convention","","Pass","Medium",""),
    ("TC-074","Sprint 5","Localization","Currency symbol correct for locale",
     "1. View bill amounts",
     "PHP symbol shown for Filipino locale","","Pass","Low",""),
    ("TC-075","Sprint 5","Accessibility","Screen reader labels on buttons",
     "1. Enable TalkBack/VoiceOver\n2. Navigate buttons",
     "All interactive elements have semantic labels","","Pass","Medium",""),
    ("TC-076","Sprint 5","Accessibility","Minimum touch target size",
     "1. Inspect tap areas",
     "All tap targets >= 48x48 dp","","Pass","Medium",""),
    ("TC-077","Sprint 5","Performance","App launch cold start < 3s",
     "1. Kill app\n2. Relaunch and time",
     "App ready in under 3 seconds","","Pass","Medium",""),
    ("TC-078","Sprint 5","Performance","Smooth scroll in long lists",
     "1. Open reading history with 50+ entries\n2. Scroll",
     "No jank; 60fps maintained","","Pass","Low",""),
    ("TC-079","Sprint 5","Security","JWT / auth token stored securely",
     "1. Log in\n2. Inspect device storage",
     "Token stored in secure storage, not plain shared prefs","","Pass","High",""),
    ("TC-080","Sprint 5","Security","Session expires after inactivity",
     "1. Log in\n2. Leave app idle for session timeout period",
     "User prompted to re-authenticate","","Pass","High",""),
    ("TC-081","Sprint 5","Security","Firestore security rules block unauthorized access",
     "1. Attempt to read another user's data via direct API call",
     "Request denied; 403 or permission-denied returned","","Pass","High",""),
    ("TC-082","Sprint 5","Security","Input sanitization prevents XSS / injection",
     "1. Enter script tags or SQL in text fields",
     "Input stored as plain text; not executed","","Pass","High",""),
    ("TC-083","Sprint 5","Offline","App shows offline banner when no internet",
     "1. Disable network\n2. Open app",
     "Offline indicator shown","","Pass","Medium",""),
    ("TC-084","Sprint 5","Offline","Cached data displayed when offline",
     "1. Load data online\n2. Disable network\n3. View data",
     "Previously loaded data still visible","","Pass","Medium",""),
    ("TC-085","Sprint 5","Offline","Data syncs when reconnected",
     "1. Go offline\n2. Make changes\n3. Reconnect",
     "Changes synced to Firestore","","Pass","High",""),
    ("TC-086","Sprint 5","Offline","New reading queued offline and synced later",
     "1. Disable network\n2. Add reading\n3. Reconnect",
     "Reading synced after reconnection","","Pass","High",""),
    ("TC-087","Sprint 5","UI/UX","All screens have back navigation",
     "1. Navigate to each inner screen\n2. Check back button/gesture",
     "Back navigation works on all screens","","Pass","Medium",""),
    ("TC-088","Sprint 5","UI/UX","Error states show user-friendly messages",
     "1. Trigger network error\n2. Check error UI",
     "Friendly error message with retry option shown","","Pass","Medium",""),
    ("TC-089","Sprint 5","UI/UX","Loading indicators shown during async operations",
     "1. Trigger save/load operation on slow network",
     "Spinner or progress indicator visible","","Pass","Low",""),
    ("TC-090","Sprint 5","UI/UX","Consistent font and color scheme",
     "1. Browse all screens",
     "Fonts and colors match design system","","Pass","Low",""),
]

BUG_HEADERS = [
    "Bug ID", "Sprint", "Module", "Bug Title",
    "Steps to Reproduce", "Expected Result", "Actual Result",
    "Severity", "Priority", "Status",
    "Reported By", "Assigned To", "Date Reported", "Remarks"
]

BUGS = [
    ("BUG-001","Sprint 1","Authentication","App crashes on login with special characters in password",
     "1. Enter password with ! @ # $ %\n2. Tap Login",
     "Successful login or proper error","App crashes with unhandled exception",
     "Critical","High","Open","QA Team","Dev Team","2025-01-10",""),
    ("BUG-002","Sprint 1","Authentication","Password field shows plain text intermittently",
     "1. Type password\n2. Tap hide/show toggle quickly multiple times",
     "Password masked or shown based on toggle","Password briefly flashes as plain text",
     "Major","High","Open","QA Team","Dev Team","2025-01-10",""),
    ("BUG-003","Sprint 1","Authentication","Forgot password email not received",
     "1. Tap Forgot Password\n2. Enter valid email\n3. Submit",
     "Reset email received within 1 minute","Email not received even after 10 minutes",
     "Major","High","Open","QA Team","Dev Team","2025-01-11",""),
    ("BUG-004","Sprint 1","Onboarding","Language selection not saved after app restart",
     "1. Select Filipino\n2. Close and reopen app",
     "Filipino language persists","App reverts to English",
     "Major","Medium","Fixed","QA Team","Dev Team","2025-01-12",""),
    ("BUG-005","Sprint 1","Authentication","Google Sign-In button unresponsive on first tap",
     "1. Cold launch\n2. Tap Google Sign-In immediately",
     "Google account picker opens","Button does nothing; requires second tap",
     "Minor","Low","Fixed","QA Team","Dev Team","2025-01-12",""),
    ("BUG-006","Sprint 2","Properties","Property list does not refresh after adding new property",
     "1. Add new property\n2. Navigate back to list",
     "New property visible in list","Old list shown; requires manual refresh",
     "Major","High","Open","QA Team","Dev Team","2025-01-18",""),
    ("BUG-007","Sprint 2","Meter Reading","OCR reads incorrect digits on low-light images",
     "1. Take meter photo in dim room",
     "Correct digits recognized","1 or 2 digits misread (e.g., 8 read as 3)",
     "Major","High","Open","QA Team","Dev Team","2025-01-19",""),
    ("BUG-008","Sprint 2","Meter Reading","Duplicate reading allowed for same date",
     "1. Add reading for Jan 30\n2. Add another reading for Jan 30",
     "Error: reading already exists for this date","Both readings saved without error",
     "Major","High","Open","QA Team","Dev Team","2025-01-20",""),
    ("BUG-009","Sprint 2","Utility Rates","Rate change retroactively updates old bills",
     "1. Generate bill at rate X\n2. Change rate to Y\n3. View old bill",
     "Old bill remains at rate X","Old bill recalculates with rate Y",
     "Critical","High","Open","QA Team","Dev Team","2025-01-21",""),
    ("BUG-010","Sprint 2","Meter Reading","Reading history chart Y-axis labels overlap on small screens",
     "1. Open chart on 5-inch screen",
     "Y-axis labels readable","Labels overlap making them unreadable",
     "Minor","Low","Open","QA Team","Dev Team","2025-01-21",""),
    ("BUG-011","Sprint 3","Bill Calculation","Bill total rounds incorrectly (off by 0.01)",
     "1. Set rate to 12.3456 per kWh\n2. Consume 100 kWh",
     "Bill = PHP 1234.56","Bill shows PHP 1234.55 (rounding error)",
     "Major","High","Open","QA Team","Dev Team","2025-01-28",""),
    ("BUG-012","Sprint 3","Budget","Over-budget alert triggers when bill equals budget",
     "1. Set budget to PHP 1000\n2. Generate bill of exactly PHP 1000",
     "No over-budget alert (equal is acceptable)","Over-budget alert triggered",
     "Minor","Medium","Open","QA Team","Dev Team","2025-01-29",""),
    ("BUG-013","Sprint 3","Bill Calculation","Tiered rate uses wrong bracket for edge values",
     "1. Set tier boundary at 100 kWh\n2. Consume exactly 100 kWh",
     "Lower tier rate applied","Higher tier rate applied to boundary value",
     "Critical","High","Open","QA Team","Dev Team","2025-01-30",""),
    ("BUG-014","Sprint 3","Budget","Budget history shows current month data for past month",
     "1. View budget history for previous month",
     "Previous month actual shown","Current month running total shown instead",
     "Major","Medium","Open","QA Team","Dev Team","2025-01-30",""),
    ("BUG-015","Sprint 3","Bill Calculation","Fixed charge applied twice when two readings in one month",
     "1. Add two readings in same month",
     "Fixed charge applied once","Fixed charge doubled",
     "Critical","High","Open","QA Team","Dev Team","2025-01-31",""),
    ("BUG-016","Sprint 4","Reminders","Reminder notification fires 1 hour early",
     "1. Set reminder for 3:00 PM",
     "Notification at 3:00 PM","Notification fires at 2:00 PM (timezone offset issue)",
     "Major","High","Retest","QA Team","Dev Team","2025-02-05","Fix applied; needs verification"),
    ("BUG-017","Sprint 4","Reminders","Deleted reminder still fires notification",
     "1. Create reminder\n2. Delete it\n3. Wait for trigger time",
     "No notification","Notification fires for deleted reminder",
     "Major","High","Open","QA Team","Dev Team","2025-02-06",""),
    ("BUG-018","Sprint 4","Dashboard","Dashboard shows stale data after background refresh",
     "1. Update reading on another device\n2. Open dashboard on first device",
     "Latest data shown","Old data shown until manual pull-to-refresh",
     "Minor","Medium","Open","QA Team","Dev Team","2025-02-07",""),
    ("BUG-019","Sprint 4","Notifications","Notification channel missing on Android 8+",
     "1. Install on Android 8 device\n2. Check notification settings",
     "App notification channel listed","No channel shown; notifications silently blocked",
     "Critical","High","Fixed","QA Team","Dev Team","2025-02-07",""),
    ("BUG-020","Sprint 4","Reminders","Recurring reminder stops after 3 occurrences",
     "1. Create monthly recurring reminder\n2. Wait 4 months",
     "Reminder fires every month indefinitely","Stops after 3rd occurrence",
     "Major","Medium","Open","QA Team","Dev Team","2025-02-08",""),
    ("BUG-021","Sprint 5","Profile","Profile photo not displayed after upload on iOS",
     "1. Upload photo on iOS device\n2. View profile",
     "Photo shown","Default avatar shown; photo not persisted",
     "Major","High","Open","QA Team","Dev Team","2025-02-14",""),
    ("BUG-022","Sprint 5","Localization","Filipino translation missing for error messages",
     "1. Set language to Filipino\n2. Trigger any error",
     "Error in Filipino","Error shown in English",
     "Minor","Medium","Open","QA Team","Dev Team","2025-02-15",""),
    ("BUG-023","Sprint 5","Offline","Offline reading sync creates duplicate on reconnect",
     "1. Add reading offline\n2. Reconnect\n3. Check readings",
     "Single reading synced","Two identical readings appear",
     "Critical","High","Open","QA Team","Dev Team","2025-02-16",""),
    ("BUG-024","Sprint 5","Security","Token not invalidated after password change",
     "1. Log in on Device A\n2. Change password on Device B\n3. Continue using Device A",
     "Device A session invalidated","Device A continues to work with old token",
     "Critical","High","Open","QA Team","Dev Team","2025-02-17",""),
    ("BUG-025","Sprint 5","Performance","App ANR on Android when loading 100+ readings",
     "1. Add 100+ readings\n2. Open history screen",
     "Screen loads within 3s","App Not Responding after 5+ seconds",
     "Critical","High","Open","QA Team","Dev Team","2025-02-18",""),
    ("BUG-026","Sprint 5","UI/UX","Back button exits app instead of navigating up",
     "1. Navigate to Budget Detail\n2. Press hardware back",
     "Return to Budget list","App closes entirely",
     "Major","High","Open","QA Team","Dev Team","2025-02-19",""),
    ("BUG-027","Sprint 5","Accessibility","Screen reader reads button labels in wrong language",
     "1. Enable TalkBack\n2. Set app to Filipino\n3. Focus button",
     "Label read in Filipino","Label read in English regardless of language setting",
     "Minor","Low","Open","QA Team","Dev Team","2025-02-19",""),
    ("BUG-028","Sprint 5","Tips","Tips screen blank after locale change without restart",
     "1. Open Tips\n2. Change language\n3. Return to Tips",
     "Tips in new language","Blank screen shown",
     "Minor","Medium","Open","QA Team","Dev Team","2025-02-20",""),
    ("BUG-029","Sprint 5","Offline","Sync conflict not resolved on concurrent edits",
     "1. Edit same reading on two devices offline\n2. Both reconnect",
     "Latest timestamp wins or user prompted","Earlier edit overwrites later edit",
     "Major","High","Open","QA Team","Dev Team","2025-02-20",""),
    ("BUG-030","Sprint 5","UI/UX","Landscape mode layout broken on tablet",
     "1. Open app on tablet in landscape",
     "Responsive layout adapts","Elements overlap; buttons outside viewport",
     "Major","Medium","Open","QA Team","Dev Team","2025-02-21",""),
]


def apply_header(ws, headers, row=1):
    hf = Font(name="Calibri", bold=True, color=CLR["header_fg"], size=11)
    hfill = fill(CLR["header_bg"])
    for col, text in enumerate(headers, start=1):
        cell = ws.cell(row=row, column=col, value=text)
        cell.font = hf
        cell.fill = hfill
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
        cell.border = thin_border()


def build_tc_sheet(wb):
    ws = wb.create_sheet("Test Cases")
    ws.merge_cells("A1:J1")
    t = ws["A1"]
    t.value = "BantayBill App - Manual Test Cases"
    t.font = Font(name="Calibri", bold=True, size=14, color="FFFFFF")
    t.fill = fill("1F4E79")
    t.alignment = Alignment(horizontal="center", vertical="center")
    ws.row_dimensions[1].height = 30

    apply_header(ws, TC_HEADERS, row=2)
    ws.row_dimensions[2].height = 30

    for r_idx, tc in enumerate(TEST_CASES, start=3):
        sprint = tc[1]
        status = tc[7]
        row_bg = SPRINT_FILL.get(sprint)
        for c_idx, val in enumerate(tc, start=1):
            cell = ws.cell(row=r_idx, column=c_idx, value=val)
            cell.alignment = Alignment(vertical="top", wrap_text=True)
            cell.border = thin_border()
            if row_bg:
                cell.fill = row_bg
        status_cell = ws.cell(row=r_idx, column=8)
        if status in STATUS_FILL_TC:
            status_cell.fill = STATUS_FILL_TC[status]
            status_cell.font = Font(name="Calibri", bold=True, size=10)
            status_cell.alignment = Alignment(horizontal="center", vertical="center")
        ws.row_dimensions[r_idx].height = 60

    col_widths = [10, 10, 18, 35, 45, 40, 30, 10, 10, 20]
    for i, w in enumerate(col_widths, start=1):
        ws.column_dimensions[get_column_letter(i)].width = w
    ws.freeze_panes = "A3"
    ws.auto_filter.ref = f"A2:J{len(TEST_CASES)+2}"


def build_bug_sheet(wb):
    ws = wb.create_sheet("Bug Report")
    ws.merge_cells("A1:N1")
    t = ws["A1"]
    t.value = "BantayBill App - Bug Report"
    t.font = Font(name="Calibri", bold=True, size=14, color="FFFFFF")
    t.fill = fill("7B2C2C")
    t.alignment = Alignment(horizontal="center", vertical="center")
    ws.row_dimensions[1].height = 30

    apply_header(ws, BUG_HEADERS, row=2)
    ws.row_dimensions[2].height = 30

    for r_idx, bug in enumerate(BUGS, start=3):
        sprint   = bug[1]
        severity = bug[7]
        status   = bug[9]
        row_bg   = SPRINT_FILL.get(sprint)
        for c_idx, val in enumerate(bug, start=1):
            cell = ws.cell(row=r_idx, column=c_idx, value=val)
            cell.alignment = Alignment(vertical="top", wrap_text=True)
            cell.border = thin_border()
            if row_bg:
                cell.fill = row_bg
        sev_cell = ws.cell(row=r_idx, column=8)
        if severity in SEV_FILL:
            sev_cell.fill = SEV_FILL[severity]
            sev_cell.font = Font(name="Calibri", bold=True, size=10)
            sev_cell.alignment = Alignment(horizontal="center", vertical="center")
        st_cell = ws.cell(row=r_idx, column=10)
        if status in STATUS_FILL_BUG:
            st_cell.fill = STATUS_FILL_BUG[status]
            st_cell.font = Font(name="Calibri", bold=True, size=10)
            st_cell.alignment = Alignment(horizontal="center", vertical="center")
        ws.row_dimensions[r_idx].height = 70

    col_widths = [10, 10, 18, 38, 45, 35, 35, 12, 10, 10, 15, 15, 15, 20]
    for i, w in enumerate(col_widths, start=1):
        ws.column_dimensions[get_column_letter(i)].width = w
    ws.freeze_panes = "A3"
    ws.auto_filter.ref = f"A2:N{len(BUGS)+2}"


def main():
    wb = openpyxl.Workbook()
    wb.remove(wb.active)
    build_tc_sheet(wb)
    build_bug_sheet(wb)
    wb.save(OUT_PATH)
    print(f"Saved: {OUT_PATH}")

if __name__ == "__main__":
    main()
