//
//  AuthView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//

import SwiftUI
import Firebase
import FirebaseAuth
import FirebaseFirestore
import GoogleSignIn
import GoogleSignInSwift

struct AuthView: View {
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 40) {
            Text("Welcome to MoveMates")
                .font(.largeTitle)
                .bold()

            GoogleSignInButton {
                signInWithGoogle()
            }
            .frame(width: 250, height: 50)
            .cornerRadius(10)

            if let errorMessage {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .padding(.horizontal)
            }
        }
    }

    private func signInWithGoogle() {
        guard let rootViewController = UIApplication.shared.connectedScenes
            .compactMap({ ($0 as? UIWindowScene)?.keyWindow?.rootViewController })
            .first else {
            self.errorMessage = "No root view controller found."
            return
        }

        GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController) { result, error in
            if let error = error {
                self.errorMessage = error.localizedDescription
                return
            }

            guard let user = result?.user,
                  let idToken = user.idToken?.tokenString else {
                self.errorMessage = "Failed to get user token."
                return
            }

            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: user.accessToken.tokenString
            )

            Auth.auth().signIn(with: credential) { authResult, error in
                if let error = error {
                    self.errorMessage = error.localizedDescription
                    return
                }

                guard let authUser = authResult?.user else { return }
                let db = Firestore.firestore()
                let userDoc = db.collection("users").document(authUser.uid)

                userDoc.getDocument { snapshot, _ in
                    if !(snapshot?.exists ?? false) {
                        userDoc.setData([
                            "uid": authUser.uid,
                            "email": authUser.email ?? "",
                            "username": authUser.displayName ?? "",
                            "photoURL": authUser.photoURL?.absoluteString ?? "",
                            "totalPoints": 0,
                            "followers": [],
                            "following": []
                        ])
                    }
                }
            }
        }
    }
}
