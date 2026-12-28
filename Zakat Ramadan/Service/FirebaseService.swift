import Foundation
import FirebaseAppCheck
import FirebaseAuth
import FirebaseCore
import FirebaseFirestore

@MainActor
final class FirebaseService {
    static let shared = FirebaseService()

    private var signInTask: Task<String, Error>?

    private init() {}

    static func configure() {
        AppCheck.setAppCheckProviderFactory(AppAttestProviderFactory())
        FirebaseApp.configure()
    }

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
        guard let id = NationalID.validated(idNumber) else { return false }
        let people = try await collection()
        for value in NationalID.lookupValues(for: id) {
            if try await document(for: value, in: people).getDocument().exists {
                return true
            }
        }
        return false
    }

    func add(name: String, idNumber: String) async throws -> Bool {
        guard let id = NationalID.validated(idNumber) else {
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
