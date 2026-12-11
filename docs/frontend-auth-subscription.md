# Frontend handoff: signup, login, and subscriptions

This document describes the existing Flutter frontend implementation in
`lib/`. It is intended as context for another AI working on the client.
It covers screens, navigation, client state, validation, and calls made by the
frontend. It does not specify backend behavior or propose a replacement design.

## 1. App structure and navigation

- The app is a Flutter application using Provider for shared `AppState`.
- `DrmsEmployeeApp` creates a `MaterialApp`; `AppRouter` in `lib/main.dart`
  selects a screen by `AppState.currentScreen`. These are string-based app
  states, not named Flutter routes.
- Screens change through `AppState.navigateTo(screen)` and usually go back via
  `AppState.goBack()`. `navigateTo` keeps a simple screen stack, except for
  root destinations such as `welcome`, `login`, and the dashboards, which
  clear it.
- Relevant route keys: `onboarding`, `welcome`, `roleSelection`, `signup`,
  `login`, `registrationWizard`, `employerWizard`, `subscription`,
  `paymentMethod`, `mainShell`, and `employerDashboard`.
- Shared visual palette is `AppColors` in `lib/ui/core/colors.dart`: dark
  blue primary (`#22348F`), deep blue, orange accent (`#F2790F`), white
  surfaces, subtle gray borders, muted text, green success, and red danger.
  Forms typically use white backgrounds, rounded 10px bordered fields,
  24px horizontal page padding, and primary-blue buttons.

## 2. Signup flow

### Entry and role selection

1. A new user reaches `WelcomeScreen`, then taps **Create Account**.
2. `RoleSelectionScreen` lets them swipe between **I am a Guard** and
   **I am an Employer** cards.
3. Selecting a card stores lowercase `employee` or `employer` in
   `AppState.userRole`, then opens `SignupScreen`.
4. Signup uses the stored role to change the title/icon and to submit the
   uppercase role value (`EMPLOYEE` or `EMPLOYER`).

### Signup screen UI

`SignupScreen` is a scrollable, stateful form. It contains:

- Email address.
- Verification channel segmented control: **Email** or **SMS** (defaults to
  email).
- Phone number plus an editable/autocomplete country calling code.
  Country choices load using `ApiService.getCountries()`. Tanzania is the
  default when present; otherwise the first returned country is used.
- Password and Verify Password fields, each with its own show/hide eye toggle.
- **Register** button, replaced by a centered progress indicator while the
  shared API loading state is active.
- Link to **Sign In**.

The back button returns to role selection. The signup form owns and disposes
its text controllers and focus node.

### Client validation and submit

`_onRegisterTap` applies these client-side checks, in order:

1. Email, password, verify-password, and phone must be non-empty.
2. Password and confirmation must match.
3. Password must be at least 8 characters and contain at least one uppercase
   letter, lowercase letter, number, and special character from the configured
   punctuation set.
4. Phone number must have at least 7 characters.

Failures are shown with a `SnackBar`. There is no separate email-format check
in this screen; server/API validation can still reject the value.

On valid input the screen sets `AppState.isApiLoading`, clears the shared API
error, and calls `ApiService.register` with email, password, role, country
calling code without `+`, phone number, and OTP channel. A successful response
stores the email in `AppState.registeredEmail` and opens a non-dismissible
`OtpDialog`; a failed response displays the returned message. The loading
state is cleared in `finally`.

### OTP verification

`OtpDialog` is a six-box numeric entry dialog:

- Input advances focus to the next box and moves backward when a box is erased.
- Filling the sixth box triggers verification automatically.
- It also has **Cancel** and **Resend Code** actions and displays whether the
  code was sent by SMS or email.
- Resend calls `ApiService.resendVerification` using the stored registered
  email and selected channel.
- Verify calls `ApiService.verifyEmail` with the stored email and six-digit
  code. A short/incomplete code and a missing stored email show a `SnackBar`.
- Invalid codes clear all boxes and focus the first one; API messages are
  surfaced in a `SnackBar`.

On success, the dialog says the email is verified and asks the user to log in,
closes, and navigates to `login`. This is the current UI behavior even though
`ApiService.verifyEmail` may also save an access token and cached user if the
response includes them. Do not assume the signup screen sends the user
straight into a wizard or subscription screen.

## 3. Login flow

### Login screen UI

`LoginScreen` has:

- **Phone number or email** identifier field. Its keyboard is configured as
  email-address input; the hint shows both an email and a `+255` phone example.
- Password field with a show/hide eye toggle.
- **Forgot password?** link.
- **Sign In** button, replaced by a progress indicator while
  `AppState.isApiLoading` is true.
- Link to **Create an account**, which leads to role selection.
- Back button to welcome.

### Submit and role-based routing

`_onSignInTap` trims both values, rejects empty values with a `SnackBar`, sets
the shared loading state, and calls `ApiService.login(identifier, password)`.
The API service stores the returned auth token and cached user on successful
login. The UI then normalizes the returned role to uppercase and populates
`AppState` user data.

Current routing after successful login:

- **Employer**: resumes employer registration state, then routes to
  `employerDashboard` if registration is complete; otherwise to
  `employerWizard`.
- **Employee**: fetches profile and registration status, stores the wizard
  step, then routes to `mainShell` if registration is considered complete;
  otherwise to `registrationWizard`.
- Missing/unknown role: attempts an employer-profile fallback; if it cannot
  identify an employer, routes back to login.
- Failed login or thrown error: displays a red error `SnackBar`; loading is
  cleared in `finally`.

The login flow loads subscription status for a completed employee before
opening `mainShell`; it does not itself force navigation to the subscription
screen. Existing employer flow likewise has separate wizard/dashboard
routing.

### Forgot password

The link opens an `AlertDialog` with an email field prefilled from the
identifier only when that identifier contains `@`.

- Empty and malformed email values are rejected client-side.
- **Send reset link** calls `ApiService.forgotPassword`.
- During the call, the action is disabled and shows a small spinner.
- Success changes the dialog to a confirmation state; failure/exception is
  shown as a red `SnackBar`.
- **Cancel** closes before success; **Done** closes after success.

## 4. Where subscription fits in the account journey

Subscriptions are presented after profile registration and can also be opened
later:

- Employee registration wizard's step 5 review/submit navigates to
  `subscription`.
- Employer wizard submission (or its completion step) navigates to
  `subscription`.
- The employee `MainShell` bottom navigation intercepts the Home tab when
  `hasActiveSubscription` is false and opens `subscription`. Other tabs are
  not blocked by that specific check.
- Employee Settings and Employer Settings each expose a Subscription entry.
- Employer job actions may also prompt the user toward subscription.

The frontend does not show a subscription checkout during signup itself. The
user first creates/verifies the account, signs in, and then completes the
appropriate registration flow before that flow sends them to subscription.

## 5. Subscription selection and management UI

`SubscriptionScreen` calls `AppState.loadSubscriptionStatus()` after its first
frame, then rebuilds from Provider state.

### Plans shown

Plan data is defined locally in the screen:

| Tier key | Display name | Display price | Numeric amount |
|---|---|---:|---:|
| `weekly` | Weekly | TZS 5,000 | 5000 |
| `monthly` | Monthly | TZS 15,000 | 15000 |
| `yearly` | Yearly | TZS 120,000 | 120000 |

Every card lists the same three benefits: view security jobs/opportunities,
use GRMS features, and priority access to opportunities. Yearly is highlighted
with a **Best Value** badge and stronger primary border.

### No active subscription

- Header: **Unlock the full GRMS experience** and plan-selection subtitle.
- Every plan card has **Select Plan**.
- Choosing a plan writes the display title and display price to
  `AppState.selectedSubscriptionPlan` and
  `AppState.selectedSubscriptionPrice`, then routes to `paymentMethod`.

### Active subscription

- Header changes to **Manage your subscription**.
- A current-plan card shows tier and validity date. Null dates are rendered as
  “the end of your current billing period.”
- If cancellation is scheduled, a warning says access remains until the end
  date.
- The current plan button is disabled. Lower/equal tiers are not selectable;
  higher tiers are labeled **Upgrade to ...** and call
  `AppState.upgradeSubscription` directly (no payment screen).
- **Cancel Subscription** opens a confirmation dialog. Confirming calls
  `AppState.cancelCurrentSubscription`; the screen disables relevant actions
  while working and shows a success/failure `SnackBar`.
- Cancellation is unavailable while already marked cancelled.

The tier ordering is locally ranked weekly < monthly < yearly. The subscription
screen's active and cancelled display depends on state loaded from the API.

## 6. Payment screen and important integration boundary

`PaymentMethodScreen` receives the chosen plan and price from `AppState` and
holds a local payment-step enum:

`network -> method -> manual or push -> processing -> success or failed`.

### UI steps

1. **Network selection**: Vodacom/M-Pesa, Airtel/Airtel Money, Tigo/Yas/Mixx
   by Yas, or Halotel/HaloPesa.
2. **Payment method**: manual USSD or payment push.
3. **Manual USSD**: displays dial instructions, a merchant reference
   placeholder (`GRMS-SUB` until gateway details are configured), amount
   reminder, and a PIN safety reminder. **I've Completed Payment** begins
   processing.
4. **Payment push**: phone number field and selected-network summary.
   **Request Payment** checks for at least 9 characters, then shows processing.
   If the number starts with `000`, the screen shows a failure state;
   otherwise it displays a “request sent” message. The user can then tap
   **I've Approved Payment**.
5. **Processing**: spinner and “Processing payment...” copy.
6. **Success**: “Payment successful,” plan/amount, selected network/method,
   and **Continue to dashboard**.
7. **Failure**: retry or return to network selection.

### Do not treat the current payment flow as live payment processing

The current frontend simulates payment progress using a 2-second
`Future.delayed`. The push flow does not make a payment-provider request; its
`000` prefix check is a local failure simulation. Manual USSD is instruction
text and user confirmation, not transaction verification. Consequently, the
success UI is not evidence that a provider confirmed a transaction.

Only when the user taps **Continue to dashboard** on the simulated success
screen does the client call `ApiService.activateSubscription(tier, amount)`.
On success it marks the local subscription active, refreshes subscription
status, and routes employers to `employerDashboard` and others to `mainShell`.
On failure it shows a support-oriented error `SnackBar`. A real payment
integration would need to replace the simulated initiation/confirmation
steps and should not rely on these local UI states as proof of payment.

## 7. State and API boundaries (frontend perspective)

`AppState` owns:

- `currentScreen` and the navigation stack.
- `userRole`, registration state, loading state, and registered email.
- Subscription active flag, tier, end date, cancellation timestamp, and
  selected plan/price.
- Subscription status parsing and the methods that wrap cancel/upgrade API
  results.

`ApiService` is the network/persistence boundary used by these screens. The
relevant client methods are:

- Auth: `register`, `verifyEmail`, `resendVerification`, `login`,
  `forgotPassword`.
- Subscription: `getSubscriptionStatus`, `activateSubscription`,
  `upgradeSubscription`, `cancelSubscription`.
- Signup country picker: `getCountries`.

Auth tokens and cached user data are managed by `ApiService`; the screens
should call its methods rather than implement HTTP/storage. Subscription UI
should continue to use Provider state and `AppState` methods rather than
maintaining a second subscription model.

## 8. Suggested files to inspect when continuing frontend work

- `lib/main.dart` — app setup and screen-key router.
- `lib/ui/state/app_state.dart` — shared routing, auth-related user state, and
  subscription state.
- `lib/ui/screens/welcome_screen.dart` — onboarding entry links.
- `lib/ui/screens/role_selection_screen.dart` — role choice.
- `lib/ui/screens/signup_screen.dart` — account form and register submit.
- `lib/ui/widgets/otp_dialog.dart` — OTP entry, verification, resend.
- `lib/ui/screens/login_screen.dart` — login, role dispatch, password reset.
- `lib/ui/screens/registration_wizard_screen.dart` and
  `lib/ui/screens/employer_wizard_screen.dart` — post-auth registration and
  subscription handoff.
- `lib/ui/screens/subscription_screen.dart` — plan selection and management.
- `lib/ui/screens/payment_method_screen.dart` — payment UI and its simulated
  behavior.
- `lib/ui/screens/main_shell.dart`, `lib/ui/screens/settings_tab.dart`, and
  `lib/ui/screens/employer_settings_tab.dart` — subscription entry points.
- `lib/services/api_service.dart` — existing frontend API calls and local
  secure-storage handling.
