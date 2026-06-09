import UserNotifications

class NotificationService {
    static let shared = NotificationService()
    private init() {}

    func requestPermission() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            return (try? await center.requestAuthorization(
                options: [.alert, .sound, .badge]
            )) ?? false
        }
        return settings.authorizationStatus == .authorized
    }

    func scheduleReminder(for entry: WorkoutScheduleEntry, minutesBefore: Int = 30) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [entry.id.uuidString])

        let content       = UNMutableNotificationContent()
        content.title     = "Workout Reminder 💪"
        content.body      = "\(entry.title) starts in \(minutesBefore) minutes!"
        content.sound     = .default

        let triggerDate = entry.date.addingTimeInterval(-Double(minutesBefore * 60))
        guard triggerDate > Date() else { return }

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: triggerDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: entry.id.uuidString,
            content:    content,
            trigger:    trigger
        )
        center.add(request)
    }

    func cancelReminder(for id: UUID) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func scheduleDailyRecommendationNotifications() {
        let center = UNUserNotificationCenter.current()

        let morningContent       = UNMutableNotificationContent()
        morningContent.title     = "Good morning! 💪"
        morningContent.body      = "No workout scheduled today. Tap to get an AI recommendation."
        morningContent.sound     = .default
        morningContent.userInfo  = ["action": "open_recommendation"]

        var morningComponents        = DateComponents()
        morningComponents.hour       = 7
        morningComponents.minute     = 0
        let morningTrigger = UNCalendarNotificationTrigger(
            dateMatching: morningComponents, repeats: true
        )
        let morningRequest = UNNotificationRequest(
            identifier: "daily_morning_recommendation",
            content:    morningContent,
            trigger:    morningTrigger
        )

        let eveningContent       = UNMutableNotificationContent()
        eveningContent.title     = "Evening check-in 🌅"
        eveningContent.body      = "You haven't worked out today. Want a quick workout recommendation?"
        eveningContent.sound     = .default
        eveningContent.userInfo  = ["action": "open_recommendation"]

        var eveningComponents        = DateComponents()
        eveningComponents.hour       = 17
        eveningComponents.minute     = 0
        let eveningTrigger = UNCalendarNotificationTrigger(
            dateMatching: eveningComponents, repeats: true
        )
        let eveningRequest = UNNotificationRequest(
            identifier: "daily_evening_recommendation",
            content:    eveningContent,
            trigger:    eveningTrigger
        )

        center.add(morningRequest)
        center.add(eveningRequest)
    }

    func cancelDailyRecommendationNotifications() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [
                "daily_morning_recommendation",
                "daily_evening_recommendation"
            ]
        )
    }
}
