# bantay_bill

High-Level Definition 
Bantay-Bill is a mobile app that helps users monitor their electric and water consumption in real time. By simply taking a photo of their meter 
weekly, the app uses OCR (optical character recognition) to read the numbers and estimate the current bill. Users can set monthly budgets 
and receive alerts when they're nearing their limit—so they can adjust usage before the actual bill arrives. 


High-Level Modules 
• User Authentication – Sign up or log in using email or Google account to securely access personal consumption data. 
• Meter Scanning (OCR) – Take photos of electric and water meters; the app reads the numbers automatically using optical character 
recognition. 
• Manual Meter Input – Backup option for manual entry when OCR fails or lighting conditions are poor. 
• Bill Estimation Engine – Real-time computation of estimated bills based on current utility rates for the user's location. 
• Budget Setup & Alerts – Set monthly budgets for electricity and water; receive push notifications at 75%, 90%, and 100% usage. 
• Consumption History – View consumption trends through interactive line graphs and bar charts on daily, weekly, or monthly basis. 
• Tips & Recommendations – Receive personalized energy and water-saving tips based on detected usage patterns. 
• Payment Reminders – Optional reminders set before the due date to avoid late payment penalties. 
• Multiple Meter Support – Manage and monitor multiple properties or multiple meters within the same account. 

Functional Requirements 
• Users can register and log in securely using email or Google account. 
• Users can take a photo of their electric or water meter; the app must accurately read the numbers using OCR. 
• Users can manually input meter readings as a fallback option when OCR is unavailable or inaccurate. 
• The app computes the estimated bill based on current rates configured for the user's location. 
• Users can set a monthly budget for both electric and water consumption. 
• The app sends push notifications when consumption reaches 75%, 90%, and 100% of the set budget. 
• Users can view historical consumption data through line graphs and bar charts. 
• The app provides energy and water-saving tips personalized based on usage patterns. 
• Users can set payment due date reminders. 

Non-Functional Requirements 
• OCR must be accurate even in low-light conditions or with slightly blurry images. 
• The app must load within 3 seconds on Android devices with standard network connectivity. 
• All user data, including meter readings and budget settings, must be encrypted both in transit and at rest. 
• The app must support offline mode for manual input; data should sync automatically when connection is restored. 
• The system should support at least 1,000 concurrent users. 
• Push notifications must be timely, customizable by the user, and non-intrusive. 
• The user interface must be simple and easy to navigate for all age groups. 
• Battery consumption should be minimal, especially when using the camera for meter scanning. 
• The app should be available in English and Filipino to accommodate local users. 
• Utility rates must be updatable through the admin dashboard without requiring users to download an app update.
