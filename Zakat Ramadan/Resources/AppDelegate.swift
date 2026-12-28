//
//  AppDelegate.swift
//  Zakat Ramadan
//
//  Created by yousef Elaidy on 09/02/2024.
//

import UIKit
import FirebaseAppCheck
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore
@main
class AppDelegate: UIResponder, UIApplicationDelegate {



    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        AppCheck.setAppCheckProviderFactory(AppAttestProviderFactory())
        FirebaseApp.configure()
        return true
    }

    // MARK: UISceneSession Lifecycle

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }
}

struct PersonRecord {
    let name: String
    let idNumber: String
}

enum NationalID {
    static func normalized(_ text: String) -> String? {
        var result = ""
        for scalar in text.unicodeScalars {
            guard scalar.properties.numericType == .decimal,
                  let digit = Character(String(scalar)).wholeNumberValue else { return nil }
            result += String(digit)
        }
        return result
    }

    static func lookupValues(for id: String) -> [String] {
        let localized = ["٠١٢٣٤٥٦٧٨٩", "۰۱۲۳۴۵۶۷۸۹"].map { alphabet in
            let digits = Array(alphabet)
            return String(id.compactMap { $0.wholeNumberValue.map { digits[$0] } })
        }
        return [id] + localized
    }
}

@MainActor
final class PersonStore {
    static let shared = PersonStore()

    private var signInTask: Task<String, Error>?

    private init() {}

    private func collection() async throws -> CollectionReference {
        _ = try await authenticatedUserID()
        return Firestore.firestore().collection("people")
    }

    private func authenticatedUserID() async throws -> String {
        if let user = Auth.auth().currentUser {
            return user.uid
        }
        if let signInTask {
            return try await signInTask.value
        }

        let task = Task {
            let result = try await Auth.auth().signInAnonymously()
            return result.user.uid
        }
        signInTask = task
        defer { signInTask = nil }
        return try await task.value
    }

    private func document(for idNumber: String, in people: CollectionReference) -> DocumentReference {
        let key = Data(idNumber.utf8).base64EncodedString()
            .replacingOccurrences(of: "/", with: "_")
        return people.document(key)
    }

    func contains(idNumber: String) async throws -> Bool {
        guard let id = NationalID.normalized(idNumber), id.count == 14 else { return false }
        let people = try await collection()
        for value in NationalID.lookupValues(for: id) {
            if try await document(for: value, in: people).getDocument().exists {
                return true
            }
        }
        return false
    }

    func add(name: String, idNumber: String) async throws -> Bool {
        guard let id = NationalID.normalized(idNumber), id.count == 14 else {
            throw CocoaError(.validationMissingMandatoryProperty)
        }
        let people = try await collection()
        let references = NationalID.lookupValues(for: id).map { document(for: $0, in: people) }
        let reference = document(for: id, in: people)
        let result = try await Firestore.firestore().runTransaction { transaction, errorPointer in
            do {
                for candidate in references {
                    if try transaction.getDocument(candidate).exists {
                        return false
                    }
                }
                transaction.setData(["name": name, "idnumber": id], forDocument: reference)
                return true
            } catch {
                errorPointer?.pointee = error as NSError
                return nil
            }
        }
        return result as? Bool == true
    }

    func fetchPeople() async throws -> [PersonRecord] {
        let snapshot = try await collection().order(by: "name").getDocuments()
        return snapshot.documents.compactMap { document in
            let data = document.data()
            guard let name = data["name"] as? String,
                  let idNumber = data["idnumber"] as? String else { return nil }
            return PersonRecord(name: name, idNumber: idNumber)
        }
    }

    func delete(idNumber: String) async throws {
        let people = try await collection()
        try await document(for: idNumber, in: people).delete()
    }

    func deleteAll() async throws {
        let people = try await collection()
        let snapshot = try await people.getDocuments(source: .server)
        let documents = snapshot.documents

        for start in stride(from: 0, to: documents.count, by: 500) {
            let batch = Firestore.firestore().batch()
            for document in documents[start..<min(start + 500, documents.count)] {
                batch.deleteDocument(document.reference)
            }
            try await batch.commit()
        }
    }
}
