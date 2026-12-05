import Foundation

/// The App Review account. Apple asks for a user name and a password that open every feature,
/// with content already in it. Atala signs in with a one-time code sent by e-mail, which a
/// reviewer cannot receive: for this one address the code screen takes the account's password
/// instead (the password is given in App Store Connect only, never kept in the code).
///
/// The account has Atala Pro, and on its first sign-in it is filled with a sample plan and a few
/// runs, so Today, Plan, Progress, the coach and the run history all have something to show.
enum DemoAccount {
    static let email = "appreview@vikstudios.com"
    /// Its identifier in Supabase Auth (also its RevenueCat app user ID).
    static let userID = "193f785e-b9a1-4ac2-94bb-3f62363c72f4"

    static func matches(email address: String) -> Bool {
        address.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == email
    }

    static func matches(userID id: String?) -> Bool {
        id == userID
    }

    /// First sign-in to an empty demo account: the sample answers, a plan built from today and a
    /// few past runs, then the app opens. Uploaded to the account like any other plan.
    @MainActor
    static func fillIfEmpty(store: AppStore) -> Bool {
        guard matches(userID: store.account?.userID), store.plan == nil || !store.hasCompletedOnboarding,
              store.runs.isEmpty else { return false }
        var answers = SampleData.answers
        answers.firstName = "Alex"
        store.answers = answers
        store.generatePlan()
        store.runs = SampleData.runs(for: store.plan)
        store.finishOnboarding()
        return true
    }
}
