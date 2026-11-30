import Foundation
import UserNotifications
import WidgetKit

/// Keeps the widget and the reminders up to date with today's progress.
enum Sync {
    /// Whether the daily reminder is on, and its time in minutes past midnight.
    static let reminderOnKey = "reminderOn"
    static let reminderTimeKey = "reminderMinutes"
    static let defaultReminderTime = 20 * 60

    static func update(_ progress: Progress) {
        let shared = UserDefaults(suiteName: Progress.groupID)
        if Progress.load(from: shared) != progress {
            progress.save(to: shared)
            WidgetCenter.shared.reloadAllTimelines()
        }
        let defaults = UserDefaults.standard
        let on = defaults.bool(forKey: reminderOnKey)
        let minutes = defaults.object(forKey: reminderTimeKey) as? Int ?? defaultReminderTime
        let reminders = on ? progress.reminders(at: minutes, now: Date()) : []
        Task { await schedule(reminders) }
    }

    /// Ask to send notifications. False if they're turned off for the app.
    static func allowNotifications() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Replace the scheduled reminders with these.
    private static func schedule(_ reminders: [Reminder]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("reminder-") }
        center.removePendingNotificationRequests(withIdentifiers: old)
        for reminder in reminders {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
        }
    }
}
