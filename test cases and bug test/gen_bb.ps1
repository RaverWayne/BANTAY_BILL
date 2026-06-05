param()
Set-StrictMode -Off

$outPath = "C:\Flutter_Projects\bantay_bill\test cases and bug test\BantayBill_QA_Document.xlsx"

$xl  = New-Object -ComObject Excel.Application
$xl.Visible        = $false
$xl.DisplayAlerts  = $false
$wb  = $xl.Workbooks.Add()

# ── colours (OLE) ──────────────────────────────────────────────────────────
function ole($r,$g,$b){ [int]($b*65536 + $g*256 + $r) }
$cNavy   = ole 31  73 125
$cBlue   = ole 68 114 196
$cLBlue  = ole 189 215 238
$cGreen  = ole 70 130  50
$cLGreen = ole 198 239 206
$cRed    = ole 192   0   0
$cLRed   = ole 255 199 206
$cAmber  = ole 255 192   0
$cLAmb   = ole 255 235 156
$cGray   = ole 242 242 242
$cWhite  = ole 255 255 255
$cBlack  = ole   0   0   0
$cLBlue2 = ole 221 235 247

# ── helpers ────────────────────────────────────────────────────────────────
function W($ws,$r,$c,$v){ $ws.Cells($r,$c).Value2 = $v }
function S($ws,$r,$c){    $ws.Cells($r,$c) }

function HdrRow($ws,$row,$cols,$texts,$bg){
    for($i=0;$i -lt $texts.Count;$i++){
        $cl = S $ws $row ($i+1)
        $cl.Value2 = $texts[$i]
        $cl.Interior.Color = $bg
        $cl.Font.Bold = $true
        $cl.Font.Color = $cWhite
        $cl.HorizontalAlignment = -4108
        $cl.VerticalAlignment   = -4108
        $cl.WrapText = $true
        $cl.Borders.LineStyle = 1
    }
}

function DataCell($ws,$r,$c,$v,$bold=$false,$bg=-1,$wrap=$true,$halign=2){
    $cl = S $ws $r $c
    $cl.Value2            = $v
    $cl.Font.Bold         = $bold
    $cl.WrapText          = $wrap
    $cl.HorizontalAlignment = $halign
    $cl.VerticalAlignment   = -4107
    if($bg -ne -1){ $cl.Interior.Color = $bg }
    $cl.Borders.LineStyle = 1
}

# ────────────────────────────────────────────────────────────────────────────
#  SHEET 1 : TEST CASES
# ────────────────────────────────────────────────────────────────────────────
$wsT = $wb.Sheets(1)
$wsT.Name = "Test Cases"

# Title row
$wsT.Cells(1,1).Value2 = "BANTAYBILL - MANUAL TEST CASES"
$wsT.Cells(1,1).Font.Bold = $true
$wsT.Cells(1,1).Font.Size = 14
$wsT.Cells(1,1).Font.Color = $cNavy
$wsT.Range("A1:J1").Merge()
$wsT.Cells(1,1).HorizontalAlignment = -4108

HdrRow $wsT 2 10 @("TC #","Category","Test Scenario","Type","Test Steps","Expected Result","Actual Result","Status","Date Tested","Tester / Remarks") $cBlue

# ── test case rows ──────────────────────────────────────────────────────────
# Each row: tc#, category, scenario, type, steps, expected, actual, status, date, remarks
$tcData = @()

# helper to add a section banner
function Sec($label){ $script:tcData += ,@("SEC",$label,"","","","","","","","") }
function TC($num,$cat,$scen,$type,$steps,$exp){
    $script:tcData += ,@($num,$cat,$scen,$type,$steps,$exp,"","NOT TESTED","","")
}

Sec "SPRINT 1 - Account Management"
TC "TC-001" "Account Management" "User registers with valid name, email and password" "Feature" `
   "1. Launch app and tap Register`n2. Enter full name, valid email, password >= 6 chars`n3. Confirm password (matching)`n4. Tap Create Account" `
   "Registration succeeds. App navigates to Email Verification screen. Firebase Auth + Firestore record created with name, email, isUserVerified=false."

TC "TC-002" "Account Management" "Registration blocked when Full Name is empty" "Negative" `
   "1. Go to Register screen`n2. Leave Full Name blank`n3. Fill all other fields correctly`n4. Tap Create Account" `
   "Inline validation error 'Please enter your name' displayed. Registration does not proceed."

TC "TC-003" "Account Management" "Registration blocked for invalid email format" "Negative" `
   "1. Go to Register screen`n2. Enter 'notanemail' in email field`n3. Tap Create Account" `
   "Inline error 'Please enter a valid email' displayed. Registration blocked."

TC "TC-004" "Account Management" "Registration blocked when password is shorter than 6 characters" "Negative" `
   "1. Enter password '12345' (5 chars)`n2. Tap Create Account" `
   "Inline error 'Password must be at least 6 characters' shown."

TC "TC-005" "Account Management" "Registration blocked when passwords do not match" "Negative" `
   "1. Enter password 'abc123'`n2. Enter confirm password 'abc456'`n3. Tap Create Account" `
   "Inline error 'Passwords do not match' shown. Registration blocked."

TC "TC-006" "Account Management" "Email verification link is sent after successful registration" "Feature" `
   "1. Complete valid registration`n2. Check registered email inbox" `
   "Verification email received with a unique Firebase link."

TC "TC-007" "Account Management" "Unverified user cannot log in" "Feature" `
   "1. Register new account but do NOT verify email`n2. Go to Login`n3. Enter credentials and tap Login" `
   "Error message displayed. Login blocked until email is verified."

TC "TC-008" "Account Management" "User logs in successfully with verified email and correct password" "Feature" `
   "1. Enter registered, verified email and correct password`n2. Tap Login" `
   "User authenticated. Redirected to Dashboard screen."

TC "TC-009" "Account Management" "Login fails with incorrect password" "Negative" `
   "1. Enter valid email with a wrong password`n2. Tap Login" `
   "Red error snackbar shown with Firebase error message. User remains on Login screen."

TC "TC-010" "Account Management" "Login fails with unregistered email" "Negative" `
   "1. Enter email not in Firebase`n2. Enter any password`n3. Tap Login" `
   "Error snackbar shown. User stays on Login screen."

TC "TC-011" "Account Management" "Password visibility toggle works on Login screen" "UI" `
   "1. Tap the eye icon on the Password field" `
   "Password text toggles between obscured (dots) and visible characters."

TC "TC-012" "Account Management" "Forgot Password sends reset email for valid address" "Feature" `
   "1. Tap 'Forgot Password?' on Login screen`n2. Enter registered email`n3. Tap 'Send Link'" `
   "Dialog closes. Green snackbar 'Password reset email sent! Check your inbox.' shown. Reset email received."

TC "TC-013" "Account Management" "Forgot Password dialog rejects empty or invalid email" "Negative" `
   "1. Open Forgot Password dialog`n2. Leave email blank or enter 'bad'`n3. Tap Send Link" `
   "Red snackbar 'Please enter a valid email' shown. No email sent."

TC "TC-014" "Account Management" "User can register or log in using Google Sign-In" "Feature" `
   "1. On Login screen tap 'Continue with Google'`n2. Select a Google account from the picker" `
   "Google OAuth completes. User redirected to Dashboard. Firebase Auth record created with Google profile data."

TC "TC-015" "Account Management" "Google Sign-In user is automatically treated as verified" "Feature" `
   "1. Sign in via Google on a fresh account" `
   "User navigates directly to Dashboard. Email Verification screen is NOT shown."

TC "TC-016" "Account Management" "User session persists after app restart" "Feature" `
   "1. Log in successfully`n2. Close the app completely`n3. Reopen app" `
   "User is taken directly to Dashboard without requiring re-login."

Sec "SPRINT 1 - Profile and Settings Management"

TC "TC-017" "Profile Management" "User can update display name from Profile screen" "Feature" `
   "1. Open menu (avatar icon) > Profile`n2. Edit Display Name field`n3. Tap 'Save Changes'" `
   "Success snackbar shown. Updated name reflected in profile header and Firebase."

TC "TC-018" "Profile Management" "Profile screen shows correct email in read-only field" "UI" `
   "1. Open menu > Profile`n2. Observe the email field" `
   "Email field populated with the registered email. Field is not editable."

TC "TC-019" "Profile Management" "Profile avatar shows Google photo when signed in via Google" "UI" `
   "1. Sign in via Google`n2. Open Profile screen" `
   "CircleAvatar displays the Google account profile photo."

TC "TC-020" "Profile Management" "Reset Meter Readings shows confirmation dialog" "Feature" `
   "1. Open Profile screen (Testing Tools section)`n2. Tap 'Reset Readings'" `
   "AlertDialog appears with warning text and Cancel / Reset buttons."

TC "TC-021" "Profile Management" "Cancelling reset dialog retains all data" "Negative" `
   "1. Tap 'Reset Readings'`n2. Tap 'Cancel' in dialog" `
   "Dialog dismisses. No data deleted. Existing readings remain intact."

TC "TC-022" "Profile Management" "User can log out via the main menu" "Feature" `
   "1. Open profile menu (top-right avatar)`n2. Tap 'Logout'" `
   "User logged out. App redirects to Login screen. Firebase session cleared."

Sec "SPRINT 2 - Meter Reading Management"

TC "TC-023" "Meter Reading - Manual" "User saves a valid electric meter reading manually" "Feature" `
   "1. On Dashboard tap the electric meter card or navigate via bottom nav Scan > Electric`n2. Enter a valid reading (numeric, > previous reading)`n3. Tap 'Save Reading'" `
   "Confirmation dialog shows consumption (kWh), estimated cost (PHP), and rate used. Tapping Done returns to Dashboard with refreshed electric readings."

TC "TC-024" "Meter Reading - Manual" "User saves a valid water meter reading manually" "Feature" `
   "1. Navigate to Manual Input for water`n2. Enter a valid reading`n3. Tap Save Reading" `
   "Water reading saved. Dashboard water card updates."

TC "TC-025" "Meter Reading - Manual" "Save blocked when reading field is empty" "Negative" `
   "1. Open Manual Meter Input`n2. Clear the reading field`n3. Tap Save Reading" `
   "Validation error 'Please enter the meter reading' shown. Save blocked."

TC "TC-026" "Meter Reading - Manual" "Save blocked for non-numeric input" "Negative" `
   "1. Enter 'abc' in reading field`n2. Tap Save Reading" `
   "Validation error 'Please enter a valid number' shown."

TC "TC-027" "Meter Reading - Manual" "Save blocked for negative reading value" "Negative" `
   "1. Enter '-100' in reading field`n2. Tap Save Reading" `
   "Validation error 'Reading cannot be negative' shown."

TC "TC-028" "Meter Reading - Manual" "Reading lower than previous triggers New Meter Cycle dialog" "Feature" `
   "1. Open Manual Meter Input (electric)`n2. Enter a value lower than the last recorded reading`n3. Tap Save Reading" `
   "AlertDialog 'New Meter Cycle' appears. Options: Cancel and 'Save as Reset'."

TC "TC-029" "Meter Reading - Manual" "Confirming meter reset saves reading with reset flag" "Feature" `
   "1. Trigger New Meter Cycle dialog (TC-028)`n2. Tap 'Save as Reset'" `
   "Reading saved with isReset=true. Dialog note 'Saved as new meter cycle' displayed."

TC "TC-030" "Meter Reading - Manual" "Info card shows previous reading and current rate" "UI" `
   "1. Open Manual Meter Input for electric`n2. Observe the info card" `
   "Info card shows last reading value (or 'No previous reading') and current rate per kWh."

TC "TC-031" "Meter Reading - Camera" "Camera screen opens with live preview and scan overlay" "Feature" `
   "1. Tap Scan nav item > 'Scan Electric Meter'" `
   "Camera preview shown. Scan frame overlay with corner brackets and animated scan line displayed."

TC "TC-032" "Meter Reading - Camera" "Flash toggle turns torch on and off" "Feature" `
   "1. Open Camera Meter screen`n2. Tap the Flash button" `
   "Flash icon changes to active. Torch turns on. Tapping again turns torch off."

TC "TC-033" "Meter Reading - Camera" "Captured photo is processed by OCR" "Feature" `
   "1. Open Camera Meter screen`n2. Align meter in scan frame`n3. Tap capture button`n4. Tap 'Scan Reading'" `
   "Detected Reading dialog shows best OCR match number."

TC "TC-034" "Meter Reading - Camera" "User can pick an image from gallery for OCR" "Feature" `
   "1. Open Camera Meter screen`n2. Tap 'Gallery'`n3. Select a clear meter photo" `
   "Selected image displayed in captured preview. Scan Reading button available."

TC "TC-035" "Meter Reading - Camera" "OCR result is pre-filled in Manual Input screen" "Feature" `
   "1. Scan image and tap 'Use Reading' in detection dialog" `
   "ManualMeterInputScreen opens with the detected number pre-filled in the reading field."

TC "TC-036" "Meter Reading - Camera" "Retake clears captured image and returns to live camera" "Feature" `
   "1. Capture photo`n2. Tap 'Retake'" `
   "App returns to live camera preview. Captured image path cleared."

TC "TC-037" "Meter Reading - History" "History screen shows summary card for electric readings" "Feature" `
   "1. Navigate to History > Electric" `
   "Summary card displays: latest estimated bill (PHP), total usage (kWh), average per reading, total estimated cost."

TC "TC-038" "Meter Reading - History" "Daily view filters chart to last 7 days" "Feature" `
   "1. Open History screen`n2. Tap 'Daily' toggle" `
   "Chart updates to show only readings from the last 7 days."

TC "TC-039" "Meter Reading - History" "Weekly view filters chart to last 28 days" "Feature" `
   "1. Open History screen`n2. Tap 'Weekly' toggle" `
   "Chart shows readings from the last 28 days (4 weeks)."

TC "TC-040" "Meter Reading - History" "Monthly view filters chart to last 6 months" "Feature" `
   "1. Open History screen`n2. Tap 'Monthly' toggle" `
   "Chart shows readings from the last 6 months."

TC "TC-041" "Meter Reading - History" "Spike badge shown on readings more than 1.5x the average" "Feature" `
   "1. Add readings with one value significantly higher than others`n2. Open History screen" `
   "Red SPIKE badge on outlier card. Red dot visible in chart legend."

TC "TC-042" "Meter Reading - History" "Empty state shown when no readings exist for a property" "UI" `
   "1. Use a fresh property (no readings)`n2. Open History > Electric" `
   "Empty state card displayed with icon and 'No readings yet' message."

TC "TC-043" "Meter Reading - History" "Pull-to-refresh reloads readings from Firestore" "Feature" `
   "1. Open History screen`n2. Pull down to refresh" `
   "Loading indicator appears. Readings list refreshed from Firestore."

Sec "SPRINT 3 - Budget Management"

TC "TC-044" "Budget Management" "User sets an electric budget for the current month" "Feature" `
   "1. Open Budget screen (bottom nav)`n2. Ensure current month chip is selected`n3. Enter 1500 in Electric Budget`n4. Tap Save Budget" `
   "Success snackbar 'Budget saved successfully' shown. Dashboard Budget Status section updates."

TC "TC-045" "Budget Management" "User sets a water budget for the current month" "Feature" `
   "1. Open Budget screen`n2. Enter 500 in Water Budget field`n3. Tap Save Budget" `
   "Water budget saved. Dashboard water budget card shows new limit."

TC "TC-046" "Budget Management" "Save Budget is disabled when both fields are empty" "Negative" `
   "1. Open Budget screen`n2. Clear both electric and water fields`n3. Observe Save Budget button" `
   "Save Budget button is disabled (greyed out). Tapping does nothing."

TC "TC-047" "Budget Management" "Budget amount below PHP 1.00 is rejected" "Negative" `
   "1. Enter '0.50' in Electric Budget`n2. Tap Save Budget" `
   "Inline error 'Amount must be at least 1.00' shown. Save blocked."

TC "TC-048" "Budget Management" "Non-numeric budget value is rejected" "Negative" `
   "1. Enter 'abc' in Electric Budget`n2. Tap Save Budget" `
   "Inline error 'Enter a valid number' shown. Save blocked."

TC "TC-049" "Budget Management" "Month selector pre-populates existing saved budget values" "Feature" `
   "1. Save a budget for current month`n2. Navigate away`n3. Reopen Budget screen" `
   "Electric and water fields are pre-populated with previously saved values."

TC "TC-050" "Budget Management" "Alert threshold info card shows 75, 90 and 100 percent rules" "UI" `
   "1. Open Budget screen`n2. Observe the alert thresholds card" `
   "Card shows 3 rows: 75% warning (amber), 90% alert (orange), 100% exceeded (red) with matching icons."

TC "TC-051" "Budget Management" "Dashboard shows amber alert banner at 75 percent spending" "Feature" `
   "1. Set electric budget to PHP 100`n2. Add meter readings totalling PHP 75 estimated cost" `
   "Amber alert banner shown on dashboard: 75% of electric budget used."

TC "TC-052" "Budget Management" "Dashboard shows red alert banner when budget is exceeded (100 percent)" "Feature" `
   "1. Set electric budget to PHP 100`n2. Add readings totalling >= PHP 100 estimated cost" `
   "Red alert banner shown on dashboard: Budget exceeded."

TC "TC-053" "Budget Management" "User can view Budget History" "Feature" `
   "1. Open Budget screen`n2. Tap 'View History'" `
   "Budget History screen opens. Past monthly budgets listed with month, electric amount, and water amount."

TC "TC-054" "Budget Management" "Notification permission banner displayed when notifications are denied" "Feature" `
   "1. Deny notification permission on the device`n2. Open Budget Setup screen" `
   "Orange notification permission denied banner visible at the top of the screen."

Sec "SPRINT 3 - Payment Reminders"

TC "TC-055" "Payment Reminders" "User creates an electric payment reminder" "Feature" `
   "1. Open menu > Payment Reminders`n2. Tap FAB (+)`n3. Select 'Electric', enter due day 15, select 3 days advance notice`n4. Tap Save" `
   "Reminder saved. List shows: 'Electric - Due day 15 . Remind 3 days before'."

TC "TC-056" "Payment Reminders" "User creates a water payment reminder" "Feature" `
   "1. Open Payment Reminders > FAB`n2. Select Water, due day 20, 5 days advance`n3. Tap Save" `
   "Water reminder saved and displayed in list."

TC "TC-057" "Payment Reminders" "Duplicate utility reminder blocked per property" "Negative" `
   "1. Create an Electric reminder`n2. Tap FAB and try to create another Electric reminder for the same property" `
   "Error snackbar: 'An Electric reminder already exists for this property.' Second reminder not created."

TC "TC-058" "Payment Reminders" "Due day outside 1 to 28 is rejected" "Negative" `
   "1. Open reminder form`n2. Enter due day '0' or '29'`n3. Tap Save" `
   "Validation error shown. Save blocked."

TC "TC-059" "Payment Reminders" "User can edit an existing reminder's due day and advance notice" "Feature" `
   "1. Tap edit (pencil) icon on an existing reminder`n2. Change due day to 10`n3. Tap Save" `
   "Reminder updated. List reflects new due day."

TC "TC-060" "Payment Reminders" "Utility type is locked when editing a reminder" "UI" `
   "1. Open edit form for an existing Electric reminder`n2. Observe Utility Type dropdown" `
   "Dropdown is disabled. Cannot change utility type in edit mode."

TC "TC-061" "Payment Reminders" "User deletes a reminder after confirming" "Feature" `
   "1. Tap delete (trash) icon on a reminder`n2. Tap 'Delete' in confirmation dialog" `
   "Reminder removed from list. Firestore record deleted."

TC "TC-062" "Payment Reminders" "Reminder deletion can be cancelled" "Negative" `
   "1. Tap delete icon on a reminder`n2. Tap 'Cancel' in dialog" `
   "Dialog closes. Reminder remains in list. No data changed."

TC "TC-063" "Payment Reminders" "Empty state message shown when no reminders exist" "UI" `
   "1. Open Reminders screen with no reminders configured" `
   "'No reminders set' message displayed in centre of screen."

Sec "SPRINT 4 - Properties Management"

TC "TC-064" "Properties Management" "User adds a new property" "Feature" `
   "1. Open menu > My Properties`n2. Tap FAB (+)`n3. Enter name 'Home'`n4. Tap Save" `
   "Property 'Home' added. Appears in properties list with creation date."

TC "TC-065" "Properties Management" "Property name cannot be blank" "Negative" `
   "1. Open property form`n2. Leave name blank`n3. Tap Save" `
   "Validation error shown. Save button disabled."

TC "TC-066" "Properties Management" "Property name cannot exceed 40 characters" "Negative" `
   "1. Enter a name with 41 characters in property form`n2. Tap Save" `
   "Validation error shown. Save blocked. maxLength=40 counter visible."

TC "TC-067" "Properties Management" "User cannot add more than 5 properties" "Negative" `
   "1. Add 5 properties`n2. Attempt to tap FAB to add a 6th" `
   "FAB is disabled. Tooltip 'Max properties reached' shown."

TC "TC-068" "Properties Management" "User renames an existing property" "Feature" `
   "1. Tap 3-dot menu on a property > Edit`n2. Change name to 'Office'`n3. Tap Save" `
   "Property renamed. List reflects new name immediately."

TC "TC-069" "Properties Management" "User sets a non-default property as the default" "Feature" `
   "1. Tap 3-dot menu on a non-default property > 'Set as Default'" `
   "Selected property gains 'Default' badge. Previous default property loses badge."

TC "TC-070" "Properties Management" "Default property cannot be deleted" "Negative" `
   "1. Tap 3-dot menu on the property with the 'Default' badge > Delete" `
   "Info dialog 'Cannot Delete Default Property' shown. Property NOT deleted."

TC "TC-071" "Properties Management" "Non-default property can be deleted after confirmation" "Feature" `
   "1. Tap 3-dot menu on a non-default property > Delete`n2. Confirm the deletion dialog" `
   "Property and all associated data permanently deleted. Removed from list."

TC "TC-072" "Properties Management" "Dashboard prompts user to add first property when none exists" "UI" `
   "1. Log in with a fresh account (no properties)`n2. Observe Dashboard" `
   "'Set Up Your First Property' card shown with 'Add Property' button."

TC "TC-073" "Properties Management" "Switching active property refreshes dashboard data" "Feature" `
   "1. Add two properties with different meter readings`n2. Switch active property from one to the other" `
   "Dashboard electric and water cards update to show readings for the newly active property."

Sec "SPRINT 4 - Utility Rate Settings"

TC "TC-074" "Utility Rate Settings" "User updates the electric rate" "Feature" `
   "1. Open menu > Utility Rates`n2. Change electric rate to 11.50`n3. Tap Save Rates`n4. Confirm dialog" `
   "Snackbar 'Utility rates updated successfully' shown. New readings use updated rate."

TC "TC-075" "Utility Rate Settings" "User updates the water rate" "Feature" `
   "1. Open Utility Rates screen`n2. Change water rate to 38.00`n3. Tap Save Rates`n4. Confirm" `
   "Water rate saved in Firestore. Subsequent readings apply updated rate per m3."

TC "TC-076" "Utility Rate Settings" "Save blocked for zero or negative rate value" "Negative" `
   "1. Enter '0' for electric rate`n2. Tap Save Rates" `
   "Error snackbar 'Please enter a valid electric rate.' shown. Firestore not updated."

TC "TC-077" "Utility Rate Settings" "Save blocked for non-numeric rate input" "Negative" `
   "1. Enter 'abc' in electric rate field`n2. Tap Save Rates" `
   "Error snackbar shown. Save blocked."

TC "TC-078" "Utility Rate Settings" "Confirmation dialog shows new rates before saving" "UI" `
   "1. Enter valid rates`n2. Tap Save Rates`n3. Read dialog content before confirming" `
   "Dialog shows 'Electric: PHP X.XX / kWh' and 'Water: PHP X.XX / m3'."

Sec "SPRINT 5 - Saving Tips"

TC "TC-079" "Saving Tips" "Tips screen displays categorised tips" "Feature" `
   "1. Open menu > Saving Tips`n2. Scroll through All Tips section" `
   "Tips grouped under 'Electric', 'Water', and 'General' sub-headers."

TC "TC-080" "Saving Tips" "Tapping a tip card opens detail dialog with full description" "Feature" `
   "1. Tap any tip card in the list" `
   "AlertDialog opens showing the tip title and full description text."

TC "TC-081" "Saving Tips" "Personalised recommendations appear when usage data is available" "Feature" `
   "1. Add at least 1 month of meter readings`n2. Open Saving Tips" `
   "Up to 3 highlighted recommendation cards shown under 'Based on Your Usage' section."

TC "TC-082" "Saving Tips" "Prompt shown when insufficient reading data exists for recommendations" "UI" `
   "1. Open Saving Tips with no or minimal readings (less than 1 month)" `
   "Message 'Add more readings to unlock personalised tips' (or equivalent) displayed."

TC "TC-083" "Saving Tips" "Error banner shown non-blocking when recommendation fetch fails" "Feature" `
   "1. Simulate network error or Firebase offline mode`n2. Open Saving Tips" `
   "Orange MaterialBanner displayed at top. General tips still shown below."

TC "TC-084" "Saving Tips" "Error banner can be dismissed by user" "UI" `
   "1. Trigger recommendation error banner`n2. Tap 'DISMISS'" `
   "Banner disappears. Tips list remains visible and usable."

Sec "SPRINT 5 - General and Performance"

TC "TC-085" "General" "Dashboard pull-to-refresh reloads meter readings from Firestore" "Feature" `
   "1. On Dashboard pull down to refresh" `
   "Loading indicator shown. Latest readings fetched and displayed."

TC "TC-086" "General" "App displays loading skeleton while data is being fetched" "UI" `
   "1. Open Dashboard or Budget screen on a slow connection`n2. Observe loading state" `
   "Skeleton placeholder boxes displayed while data loads. No blank or broken UI."

TC "TC-087" "General" "About App dialog shows correct app name and version" "UI" `
   "1. Open menu > About App" `
   "Standard about dialog shows 'BantayBill', version string, and description text."

TC "TC-088" "General" "Daily tip card is visible on Dashboard" "UI" `
   "1. Open Dashboard`n2. Scroll to Daily Tip card" `
   "DailyTipCard widget is rendered with a relevant tip for the day."

TC "TC-089" "General" "Bottom navigation highlights correct section on tap" "UI" `
   "1. Tap each bottom nav item in sequence" `
   "Each nav item triggers the correct action: Dashboard refresh, Scan options, History options, Budget screen, Settings options."

TC "TC-090" "Localization" "App displays English strings by default" "Feature" `
   "1. Set device locale to English (en)`n2. Launch app" `
   "All visible UI labels use English ARB strings. No raw key strings visible."

# ── write rows ──────────────────────────────────────────────────────────────
$row = 3
foreach ($rec in $tcData) {
    $isSec = ($rec[0] -eq "SEC")

    if ($isSec) {
        $cl = S $wsT $row 1
        $cl.Value2 = $rec[1]
        $cl.Font.Bold = $true
        $cl.Interior.Color = $cLBlue2
        $cl.Borders.LineStyle = 1
        $wsT.Range($wsT.Cells($row,1),$wsT.Cells($row,10)).Merge()
        $wsT.Rows($row).RowHeight = 20
    } else {
        for ($c = 1; $c -le 10; $c++) {
            $cl = S $wsT $row $c
            $cl.Value2 = $rec[$c-1]
            $cl.WrapText = $true
            $cl.VerticalAlignment = -4107
            $cl.Borders.LineStyle = 1
            if ($c -eq 1) { $cl.Font.Bold = $true; $cl.HorizontalAlignment = -4108 }
            # Type colour
            if ($c -eq 4) {
                switch ($rec[3]) {
                    "Negative" { $cl.Interior.Color = $cLRed }
                    "Feature"  { $cl.Interior.Color = $cLGreen }
                    "UI"       { $cl.Interior.Color = $cLAmb }
                }
            }
            # Status colour
            if ($c -eq 8) {
                switch ($rec[7]) {
                    "PASS"       { $cl.Interior.Color = $cLGreen; $cl.Font.Bold = $true }
                    "FAIL"       { $cl.Interior.Color = $cLRed;   $cl.Font.Bold = $true }
                    "NOT TESTED" { $cl.Interior.Color = $cGray }
                    "RE-TEST"    { $cl.Interior.Color = $cLAmb }
                    "BLOCKED"    { $cl.Interior.Color = $cLRed }
                }
            }
        }
        $wsT.Rows($row).RowHeight = 65
    }
    $row++
}

# column widths
$tw = @(8,24,36,12,52,52,30,14,13,22)
for ($c = 1; $c -le 10; $c++) { $wsT.Columns($c).ColumnWidth = $tw[$c-1] }
$wsT.Rows(1).RowHeight = 22
$wsT.Rows(2).RowHeight = 28

$wsT.Activate()
$xl.ActiveWindow.SplitRow = 2
$xl.ActiveWindow.FreezePanes = $true

# ────────────────────────────────────────────────────────────────────────────
#  SHEET 2 : BUG TEST
# ────────────────────────────────────────────────────────────────────────────
$wsB = $wb.Sheets.Add([System.Reflection.Missing]::Value, $wsT)
$wsB.Name = "Bug Test"

$wsB.Cells(1,1).Value2 = "BANTAYBILL - BUG TEST LOG"
$wsB.Cells(1,1).Font.Bold = $true
$wsB.Cells(1,1).Font.Size = 14
$wsB.Cells(1,1).Font.Color = $cNavy
$wsB.Range("A1:L1").Merge()
$wsB.Cells(1,1).HorizontalAlignment = -4108

HdrRow $wsB 2 12 @("ID","Date Logged","Reported By","Module / Feature","Bug / Revision Description","Developer Assigned","Severity","Priority","Status","Start Date","Fixed Date","Comments") $cNavy

# Bug rows: id, date, reporter, module, desc, dev, sev, pri, status, start, fixed, comments
$bugData = @(
  ,@("BUG-001","06-05-2026","QA 1","Account Management - Register","Registration form accepts an empty Full Name field. No validation error is shown when the field is left blank.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-002","06-05-2026","QA 1","Account Management - Register","Password and Confirm Password mismatch does not display an inline error immediately when the user taps outside the field without tapping Create Account.","Developer 1","Medium","Medium","Open","","",""),
  ,@("BUG-003","06-05-2026","QA 1","Account Management - Login","Login button remains tappable while authentication is in progress (isLoading = true). Double-tap can submit the form twice.","Developer 1","Medium","High","Open","","",""),
  ,@("BUG-004","06-05-2026","QA 1","Account Management - Login","Forgot Password dialog does not pre-fill the email field even when the email text field on the Login screen already contains a valid email.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-005","06-05-2026","QA 1","Account Management - Google Sign-In","Tapping Continue with Google twice in quick succession triggers duplicate authentication requests. Second tap should be ignored during loading.","Developer 1","Medium","Medium","Open","","",""),
  ,@("BUG-006","06-05-2026","QA 1","Dashboard","Dashboard does not auto-refresh meter readings after returning from ManualMeterInputScreen when no reading was saved (saved == false or null).","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-007","06-05-2026","QA 1","Dashboard","Budget status section shows skeleton loader indefinitely when the user has no properties (needsFirstProperty = true) instead of showing the setup prompt.","Developer 1","Medium","Medium","Open","","",""),
  ,@("BUG-008","06-05-2026","QA 1","Meter Reading - Manual Input","Entering a meter reading of '0' is accepted without any warning, even when a previous higher reading already exists in Firestore.","Developer 1","Medium","Medium","Open","","",""),
  ,@("BUG-009","06-05-2026","QA 1","Meter Reading - Manual Input","After confirming a meter reset, navigating back to the dashboard still shows the old reading value in the electric or water card until the user manually pulls to refresh.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-010","06-05-2026","QA 1","Meter Reading - Camera","Tapping Scan while camera permission is denied causes the app to crash instead of displaying a user-friendly permission denied error message.","Developer 1","Critical","High","Open","","",""),
  ,@("BUG-011","06-05-2026","QA 1","Meter Reading - Camera","Flash toggle button does not display a disabled or unavailable state on devices that do not support torch mode. An unexpected error snackbar appears instead.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-012","06-05-2026","QA 1","Meter Reading - History","History chart displays 'Add at least 2 readings' message even when 2 readings exist but both fall outside the selected date filter range (Daily view).","Developer 1","Medium","Medium","Open","","",""),
  ,@("BUG-013","06-05-2026","QA 1","Meter Reading - History","Spike detection marks readings at exactly 1.5x the average as spikes. The condition should be strictly greater than 1.5x, not greater than or equal to.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-014","06-05-2026","QA 1","Budget Management","Budget Setup screen allows tapping Save Budget when both fields are cleared, even though the _canSave guard should prevent this.","Developer 1","High","High","Open","","",""),
  ,@("BUG-015","06-05-2026","QA 1","Budget Management","Selecting a future or past month chip does not pre-populate the electric and water fields with saved Firestore budget values for that month.","Developer 1","Medium","Medium","Open","","",""),
  ,@("BUG-016","06-05-2026","QA 1","Budget Management","Alert thresholds info card is always visible on the Budget Setup screen even when no budget has been saved for the selected month.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-017","06-05-2026","QA 1","Budget Management - History","Budget History screen shows no content and no empty-state message when the user has never saved a budget.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-018","06-05-2026","QA 1","Payment Reminders","When a duplicate utility reminder is created for the same property, the duplicate-check error snackbar is shown but the UI briefly navigates before returning, causing a visible flicker.","Developer 1","Medium","Medium","Open","","",""),
  ,@("BUG-019","06-05-2026","QA 1","Payment Reminders","Reminder list does not reflect an updated due day immediately after editing. The user must pull to refresh or re-navigate to see the change.","Developer 1","Medium","Medium","Open","","",""),
  ,@("BUG-020","06-05-2026","QA 1","Payment Reminders","Deleting a reminder while offline silently fails. No error message is shown and no retry is queued for when connectivity is restored.","Developer 1","High","High","Open","","",""),
  ,@("BUG-021","06-05-2026","QA 1","Properties Management","Property form saves a name consisting entirely of whitespace characters (e.g., spaces only). The trim check should reject whitespace-only names.","Developer 1","Medium","Medium","Open","","",""),
  ,@("BUG-022","06-05-2026","QA 1","Properties Management","After successfully setting a non-default property as default via the popup menu, no visual confirmation (snackbar or immediate badge update) is shown to the user.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-023","06-05-2026","QA 1","Properties Management","FAB to add a property remains briefly tappable when the count is exactly 5 before the atMax guard disables it, potentially allowing a race condition.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-024","06-05-2026","QA 1","Profile Management","Reset Meter Readings uses a hardcoded 'default' property ID (confirmed TODO in source code). Readings for the currently active property are not correctly targeted.","Developer 1","High","High","Open","","","Confirmed open TODO in source code"),
  ,@("BUG-025","06-05-2026","QA 1","Profile Management","Saving the profile with the same display name as the current one still triggers a Firebase Auth updateProfile call and shows a success snackbar. No change detection is implemented.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-026","06-05-2026","QA 1","Utility Rate Settings","Entering a non-numeric value in a rate field and tapping Save Rates closes the dialog first, then shows the error snackbar behind the now-closed dialog overlay.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-027","06-05-2026","QA 1","Saving Tips","Tips screen shows a loading indicator placeholder only briefly, then goes blank while personalized recommendations are still being fetched on first open.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-028","06-05-2026","QA 1","Saving Tips","The tip detail dialog has no scroll capability. Long fullDescription text overflows the dialog area on small screen devices.","Developer 1","Medium","Medium","Open","","",""),
  ,@("BUG-029","06-05-2026","QA 1","Localization","When the device locale is set to an unsupported language the app displays raw ARB key strings (e.g., 'failedToLoadReadings') instead of falling back to the default English strings.","Developer 1","Low","Low","Open","","",""),
  ,@("BUG-030","06-05-2026","QA 1","General - UI","The pull-to-refresh spinner on the Dashboard does not stop after an error occurs during _loadLatestReadings. The spinner remains visible even after the error snackbar appears.","Developer 1","Low","Low","Open","","","")
)

$row = 3
foreach ($b in $bugData) {
    for ($c = 1; $c -le 12; $c++) {
        $cl = S $wsB $row $c
        $cl.Value2 = $b[$c-1]
        $cl.WrapText = $true
        $cl.VerticalAlignment = -4107
        $cl.Borders.LineStyle = 1
        if ($c -eq 1) { $cl.Font.Bold = $true; $cl.HorizontalAlignment = -4108 }
        # Severity
        if ($c -eq 7) {
            switch ($b[6]) {
                "Critical" { $cl.Interior.Color = $cRed;   $cl.Font.Color = $cWhite; $cl.Font.Bold = $true }
                "High"     { $cl.Interior.Color = $cLRed }
                "Medium"   { $cl.Interior.Color = $cLAmb }
                "Low"      { $cl.Interior.Color = $cGray }
            }
        }
        # Priority
        if ($c -eq 8) {
            switch ($b[7]) {
                "High"   { $cl.Interior.Color = $cLRed }
                "Medium" { $cl.Interior.Color = $cLAmb }
                "Low"    { $cl.Interior.Color = $cGray }
            }
        }
        # Status
        if ($c -eq 9) {
            switch ($b[8]) {
                "Open"                 { $cl.Interior.Color = $cLRed }
                "In Progress"          { $cl.Interior.Color = $cLAmb }
                "Closed"               { $cl.Interior.Color = $cLGreen }
                "Pending Verification" { $cl.Interior.Color = $cLBlue }
            }
        }
    }
    $wsB.Rows($row).RowHeight = 55
    $row++
}

$bw = @(9,14,12,28,58,16,10,10,22,13,13,30)
for ($c = 1; $c -le 12; $c++) { $wsB.Columns($c).ColumnWidth = $bw[$c-1] }
$wsB.Rows(1).RowHeight = 22
$wsB.Rows(2).RowHeight = 28

$wsB.Activate()
$xl.ActiveWindow.SplitRow = 2
$xl.ActiveWindow.FreezePanes = $true

# ── move Bug Test after Test Cases ─────────────────────────────────────────
$wsB.Move([System.Reflection.Missing]::Value, $wsT)

# ── clean up extra sheets ───────────────────────────────────────────────────
while ($wb.Sheets.Count -gt 2) {
    $wb.Sheets($wb.Sheets.Count).Delete()
}

# ── save ────────────────────────────────────────────────────────────────────
$wb.SaveAs($outPath, 51)
$wb.Close($false)
$xl.Quit()
[System.Runtime.InteropServices.Marshal]::ReleaseComObject($xl) | Out-Null
Write-Host "Saved: $outPath"
