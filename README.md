# FitSphere — iOS Fitness App

> **For AI models reading this repo:** This document describes the full architecture, environment constraints, design decisions, and known patterns used in this codebase. Read this before suggesting changes.

---

## Project Overview

FitSphere is a native iOS fitness app built with SwiftUI and MVVM. It combines real-time AI pose detection (Apple Vision framework), AI-generated workout plans (Groq LLM API), HealthKit integration, Firebase backend, and a workout scheduling calendar into a single dark-themed app.

**App name in code:** `ProjectAPPFitness`  
**Display name:** `FitSphere`  
**Bundle ID:** `njxzc.edu.cn.ProjectAPPFitness`  
**Version:** 1.0 (build 1)

---

## Environment Constraints

These constraints are hard requirements. Do not suggest changes that violate them.

| Constraint | Value |
|---|---|
| Xcode | 14.3.1 (14E300c) |
| macOS | 13.7.5 Ventura (22H527) |
| Swift | 5.8 (project file says 5.0 but actual language features used are Swift 5.8) |
| iOS Deployment Target | **16.4 minimum** |
| Target Device | iPhone (primary: iPhone X) |
| Architecture | SwiftUI + MVVM |
| Concurrency | Swift structured concurrency (`async/await`, `Task`, `@MainActor`) |
| No new dependencies | All library changes must use existing SPM packages only |

### Swift 5.8 / Xcode 14 Specific Gotchas

- `@ViewBuilder` is required on computed `some View` properties that contain `let` bindings before the view expression — the type checker exhausts without it
- Large `VStack` bodies (10+ items with `if`/`if let` branches) must be split into multiple `@ViewBuilder` properties to avoid "Extra argument in call" errors
- `var` captures in `Task` closures are rejected by strict concurrency — always copy to a `let` constant before crossing an actor boundary
- `VNConfidence` is `Float`, not `Double` — cast explicitly when comparing with `Double` thresholds
- `GENERATE_INFOPLIST_FILE = NO` because the project uses a custom `Info.plist`; both cannot be active simultaneously

---

## Architecture

```
ProjectAPPFitness/
├── ProjectAPPFitnessApp.swift     # @main, Firebase init, environment objects
├── ContentView.swift              # TabView (5 tabs), onboarding gate
├── Models/
│   ├── UserProfile.swift          # @Published ObservableObject, persisted to UserDefaults
│   ├── ExerciseSession.swift      # Completed session data model
│   ├── WorkoutPlan.swift          # AI-generated plan model
│   ├── WorkoutSchedule.swift      # WorkoutScheduleStore — calendar entries
│   ├── WorkoutTemplate.swift      # Predefined workout templates
│   └── ExerciseCatalog.swift      # Exercise library data
├── ViewModels/
│   ├── DashboardViewModel.swift   # HealthKit aggregation, greeting, calorie progress
│   ├── WorkoutViewModel.swift     # AI plan generation via Groq, caching
│   └── CameraViewModel.swift      # Session timer, form score recording, session summary
├── Services/
│   ├── PoseDetectionService.swift # Vision framework pose analysis — SEE BELOW
│   ├── CameraService.swift        # AVCaptureSession, frame delivery
│   ├── HealthKitService.swift     # HKHealthStore queries
│   ├── GroqService.swift          # Groq LLM API (workout plan + AI coach chat)
│   ├── AuthService.swift          # Firebase Auth + Google Sign-In
│   ├── NotificationService.swift  # UNUserNotificationCenter
│   ├── ExerciseCatalogService.swift
│   └── ExerciseClassifierService.swift  # CoreML classifier
├── Views/
│   ├── Dashboard/DashboardView.swift    # Tab 0 — health stats, progress
│   ├── Workout/WorkoutView.swift        # Tab 1 — AI plan, catalog, chat
│   ├── Camera/CameraView.swift          # Tab 2 — live form check — SEE BELOW
│   ├── Profile/ProfileView.swift        # Tab 3 — user stats, session history
│   ├── Calendar/CalendarView.swift      # Tab 4 — workout schedule
│   ├── Auth/                            # Login / register
│   └── Onboarding/OnboardingView.swift  # First-launch setup
├── Extensions/
│   ├── Color+Theme.swift          # All app colors as static Color extensions
│   └── View+Extensions.swift      # fitSphereCard(), sectionLabel(), accentBadge(), if()
└── Resources/
```

---

## Design System

All UI uses a consistent dark theme. **Never use raw hex values in views** — always use these semantic color names:

| Token | Hex | Usage |
|---|---|---|
| `Color.appBackground` | `#0F0F0F` | Screen backgrounds |
| `Color.appSurface` | `#1A1A1A` | Cards, panels |
| `Color.appSurfaceUp` | `#242424` | Dividers, elevated surfaces |
| `Color.appAccent` | `#10B981` | Primary actions, good feedback, progress |
| `Color.appAccentMuted` | `#065F46` | Accent backgrounds |
| `Color.appTextPrimary` | `#FFFFFF` | Primary text |
| `Color.appTextSecondary` | `#9CA3AF` | Secondary text, labels |
| `Color.appTextMuted` | `#4B5563` | Disabled, placeholder text |
| `Color.appDanger` | `#EF4444` | Errors, stop actions |
| `Color.appWarning` | `#F59E0B` | Warnings, rest timers |

**Reusable view modifiers** (defined in `View+Extensions.swift`):
- `.fitSphereCard()` — standard card padding + surface background + rounded corners
- `.sectionLabel(_ text:)` — uppercase caption label style (use as method on a View, not free function inside ViewBuilder)
- `.accentBadge(_ text:)` — small green pill badge
- `.if(_ condition:)` — conditional view modifier

---

## PoseDetectionService — Key Design Decisions

This service is the most complex file. Read carefully before editing.

### Threading Model
- `detect(sampleBuffer:)` — called on `sessionQueue` (background thread)
- All `analyze*` methods and all `@Published` mutations — `@MainActor` only
- `var` values computed on background thread must be copied to `let` before any `Task { @MainActor }` closure

### Detection Pipeline
1. `detect()` calls `tryDetect()` with `.leftMirrored` orientation (primary)
2. For push-up/plank (`horizontalExercise == true`), also tries `.upMirrored` as fallback if primary yields < 6 joints
3. Each `tryDetect()` creates its own `VNImageRequestHandler` — never reuse across orientations
4. `extractJoints()` filters by `adaptiveConfidenceThreshold` (starts 0.6, floors at 0.35)
5. `analyzeForm()` merges live joints with `lastKnownJoints` cache (persists up to 4 frames)
6. Exercise-specific `analyze*()` method runs on merged+smoothed joints

### Smoothing
- Joint positions: exponential moving average (`smoothingFactor = 0.4`)
- Angles: median filter over 5-frame history + 2σ outlier removal

### Rep Counting
- `isDown` flag tracks down phase
- `canCountRep()` enforces 500ms minimum between reps
- `lastRepTime` stamped on every successful rep

### Per-Exercise Minimum Joint Requirements
| Exercise | Required joints |
|---|---|
| squat | ≥ 8 joints (general) |
| pushup | shoulders + elbows + (wrists OR hips) |
| plank | shoulders + hips (ankles optional) |
| lunge | ≥ 8 joints (general) |

### Feedback System
- `FormFeedback` struct: message, severity, angle, targetMin, targetMax
- `FeedbackSeverity`: `.good` (green) / `.warning` (yellow) / `.error` (red) / `.info` (grey)
- `formFeedbacks: [FormFeedback]` — full list for current frame
- `primaryFeedback: FormFeedback?` — shown in control panel badge
- `coachingMessage` + `coachingTrigger` — triggers large banner overlay in CameraView; only `.warning` and `.error` fire this, never `.good`

---

## CameraView — Key Design Decisions

### Layout Modes
- **Portrait:** `safeAreaInset(edge: .bottom)` for `controlPanel`
- **Landscape:** `safeAreaInset(edge: .trailing)` for `landscapeControlPanel`
- Orientation detected via `GeometryReader` size comparison

### Control Panel Visibility
- Auto-hides 3 seconds after session starts
- Tap anywhere on camera feed to toggle
- Auto-shows again when session ends

### Coaching Banner
- Slides up from bottom, sits above the control panel (`padding(.bottom: 180)` portrait, `20` landscape)
- `allowsHitTesting(false)` — never blocks camera interaction
- Auto-dismisses after 2.5 seconds via `Task.sleep`
- New banner cancels in-flight dismiss task (`coachingBannerTask?.cancel()`)

### Detection Quality Badge
- Shows during active session only
- `●●●` green ≥ 10 joints / `●●○` yellow ≥ 6 / `●○○` red < 6

### Do NOT change these without understanding full impact
- `PoseOverlayView` — draws skeleton lines and angle arc on camera feed
- `CameraPreviewView` — `UIViewRepresentable` wrapping `AVCaptureVideoPreviewLayer`
- `landscapeControlPanel` — separate from `controlPanel`, do not merge
- `formAccuracyOverlay` — ring in top-right during active session

---

## External Dependencies (SPM)

| Package | Version | Used for |
|---|---|---|
| `firebase-ios-sdk` | ≥ 10.0.0 (pinned 10.29.0) | Auth, Firestore, Analytics, Messaging, Storage, Functions, Database |
| `GoogleSignIn-iOS` | ≥ 7.0.0 (pinned 7.1.0) | Google OAuth login |

### Firebase Products in use
`FirebaseAnalytics`, `FirebaseAuth`, `FirebaseDatabase`, `FirebaseFirestore`,
`FirebaseFunctions`, `FirebaseMessaging`, `FirebaseStorage`

### Apple Frameworks in use
`SwiftUI`, `Vision`, `AVFoundation`, `HealthKit`, `CoreML`,
`UserNotifications`, `UIKit`, `Foundation`, `Charts`

---

## Data Persistence

| Data | Storage |
|---|---|
| User profile (name, weight, goals) | `UserDefaults` via `UserProfile` ObservableObject |
| Exercise sessions | `UserDefaults` (`fitsphere_sessions`) |
| Workout schedule | `UserDefaults` (`fitsphere_schedule`) |
| Cached AI workout plan | `UserDefaults` (`fitsphere_cached_plan`) |
| Auth state | Firebase Auth SDK (persistent) |
| Exercise catalog | Remote fetch + in-memory cache (`ExerciseCatalogService`) |

---

## Environment Variables (`.env`)

The project uses a `.env` file for API keys. **This file is gitignored and must never be committed.**

Keys used:
- `GROQ_API_KEY` — Groq LLM API for workout plan generation and AI coach chat

Firebase config is stored in `GoogleService-Info.plist` (also gitignored in a real deploy).

---

## Known Build Quirks

1. **`GENERATE_INFOPLIST_FILE = NO`** — custom `Info.plist` provides all bundle keys including `CFBundleVersion`; enabling auto-generation causes "duplicate output file" error
2. **`Info.plist` must NOT be in Copy Bundle Resources** — it is referenced only via `INFOPLIST_FILE` build setting
3. **SPM packages** — after clearing DerivedData, run `xcodebuild -resolvePackageDependencies` or use File → Packages → Resolve Package Versions in Xcode before building
4. **Provisioning** — `CODE_SIGN_STYLE = Automatic`, Team ID `CT956VYJQ9`; if a stale `.mobileprovision` UUID error appears, clean DerivedData and let Xcode re-resolve

---

## Tab Structure

| Index | Tab | View | Description |
|---|---|---|---|
| 0 | Dashboard | `DashboardView` | HealthKit stats, calorie ring, body metrics, weekly summary |
| 1 | Workout | `WorkoutView` | AI plan generation, exercise catalog, AI coach chat |
| 2 | Form Check | `CameraView` | Live pose detection with real-time form feedback |
| 3 | Profile | `ProfileView` | User stats, BMI, TDEE, session history |
| 4 | Calendar | `CalendarView` | Workout schedule, completion tracking |

Tab switching from code: post `NSNotification.Name("SwitchToTab")` with `userInfo: ["tab": Int]`.

---

## AI Integration Points

### Groq API (`GroqService.swift`)
- Generates personalized workout plans based on `UserProfile` data
- Powers AI coach chat (`AICoachChatView`)
- Model: configured in `GroqService` (check file for current model name)

### Apple Vision (`PoseDetectionService.swift`)
- `VNDetectHumanBodyPoseRequest` — human body pose, 14 joints tracked
- Runs at ~10 fps (every 3rd camera frame via `frameSkip = 2`)
- No third-party pose library — pure Vision framework

### CoreML (`ExerciseClassifierService.swift`)
- Classifies exercise type from camera frames
- Runs every 30th frame (separate from Vision pose detection)
- Confidence shown in `classifierBadge` overlay (only when > 0.7)
