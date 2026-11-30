import Contacts
import ContactsUI
import MessageUI
import UIKit

/// Sending straight to your friends: picking them from Contacts, and a Messages screen already addressed to
/// them. Both are UIKit screens, presented over whatever's showing. Picking from Contacts this way needs no
/// permission, since the app only gets the numbers you pick.
enum Messages {
    /// Messages can send from this phone.
    static var canSend: Bool { MFMessageComposeViewController.canSendText() }

    private static var composing: ComposeDelegate?
    private static var picking: PickerDelegate?

    /// Messages, addressed and filled in. `done` gets whether it was sent.
    static func compose(to recipients: [String], body: String, done: @escaping (Bool) -> Void) {
        guard canSend, let top = topViewController() else { return done(false) }
        let delegate = ComposeDelegate { sent in
            composing = nil
            done(sent)
        }
        composing = delegate
        let controller = MFMessageComposeViewController()
        controller.recipients = recipients
        controller.body = body
        controller.messageComposeDelegate = delegate
        top.present(controller, animated: true)
    }

    /// Contacts, to pick the phone numbers or emails to send to.
    static func pickFriends(_ picked: @escaping ([Friend]) -> Void) {
        guard let top = topViewController() else { return }
        let delegate = PickerDelegate { friends in
            picking = nil
            picked(friends)
        }
        picking = delegate
        let picker = CNContactPickerViewController()
        picker.displayedPropertyKeys = [CNContactPhoneNumbersKey, CNContactEmailAddressesKey]
        picker.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0 OR emailAddresses.@count > 0")
        picker.delegate = delegate
        top.present(picker, animated: true)
    }

    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        var top = scene?.keyWindow?.rootViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }

    private final class ComposeDelegate: NSObject, MFMessageComposeViewControllerDelegate {
        let done: (Bool) -> Void
        init(done: @escaping (Bool) -> Void) { self.done = done }

        func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
            controller.dismiss(animated: true)
            done(result == .sent)
        }
    }

    private final class PickerDelegate: NSObject, CNContactPickerDelegate {
        let picked: ([Friend]) -> Void
        init(picked: @escaping ([Friend]) -> Void) { self.picked = picked }

        /// Several numbers or emails at once.
        func contactPicker(_ picker: CNContactPickerViewController, didSelectContactProperties contactProperties: [CNContactProperty]) {
            picked(contactProperties.compactMap { property in
                let address = (property.value as? CNPhoneNumber)?.stringValue ?? (property.value as? String)
                guard let address, !address.isEmpty else { return nil }
                let name = CNContactFormatter.string(from: property.contact, style: .fullName) ?? address
                return Friend(name: name, address: address)
            })
        }

        func contactPickerDidCancel(_ picker: CNContactPickerViewController) {
            picked([])
        }
    }
}
