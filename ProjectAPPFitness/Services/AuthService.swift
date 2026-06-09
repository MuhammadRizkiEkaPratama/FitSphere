import Foundation
import FirebaseAuth
import FirebaseFirestore
import FirebaseCore
import GoogleSignIn
import UIKit

@MainActor
class AuthService: ObservableObject {
    @Published var currentUser: FirebaseAuth.User? = Auth.auth().currentUser
    @Published var isLoading  = false
    @Published var errorMessage: String? = nil

    weak var userProfile:  UserProfile?  = nil
    weak var sessionStore: SessionStore? = nil
    weak var scheduleStore: WorkoutScheduleStore? = nil

    private var authListener: AuthStateDidChangeListenerHandle?

    init() {
        authListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
                if let uid = user?.uid {
                    self?.sessionStore?.firestoreUID  = uid
                    self?.scheduleStore?.firestoreUID = uid
                    await self?.userProfile?.loadFromFirestore(uid: uid)
                } else {
                    self?.userProfile?.firestoreUID   = nil
                    self?.sessionStore?.firestoreUID  = nil
                    self?.scheduleStore?.firestoreUID = nil
                }
            }
        }
    }

    var isAuthenticated: Bool { currentUser != nil }

    // MARK: – Email / Password

    func signUp(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            try await saveUserIfNeeded(uid: result.user.uid, email: email)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func signIn(email: String, password: String) async {
        isLoading = true
        errorMessage = nil
        do {
            _ = try await Auth.auth().signIn(withEmail: email, password: password)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: – Google Sign-In

    func signInWithGoogle() async {
        isLoading = true
        errorMessage = nil

        guard let clientID = FirebaseApp.app()?.options.clientID else {
            errorMessage = "Firebase configuration error."
            isLoading = false
            return
        }

        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)

        guard
            let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let rootVC = windowScene.keyWindow?.rootViewController
        else {
            errorMessage = "Could not find root view controller."
            isLoading = false
            return
        }

        do {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootVC)
            guard let idToken = result.user.idToken?.tokenString else {
                errorMessage = "Google sign-in failed: missing ID token."
                isLoading = false
                return
            }
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: result.user.accessToken.tokenString
            )
            let authResult = try await Auth.auth().signIn(with: credential)
            try await saveUserIfNeeded(uid: authResult.user.uid, email: authResult.user.email ?? "")
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    // MARK: – Sign Out

    func signOut() {
        errorMessage = nil
        do {
            try Auth.auth().signOut()
            GIDSignIn.sharedInstance.signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: – Firestore

    private func saveUserIfNeeded(uid: String, email: String) async throws {
        let ref = Firestore.firestore().collection("users").document(uid)
        let snap = try await ref.getDocument()
        guard !snap.exists else { return }
        try await ref.setData([
            "uid":       uid,
            "email":     email,
            "createdAt": FieldValue.serverTimestamp()
        ])
    }
}
