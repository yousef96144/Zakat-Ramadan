# Zakat Ramadan

An Arabic-language iOS app for registering people by name and national ID. Users can enter details manually or scan them, check for duplicates, and review the list and total count.

## Run locally

1. Use Xcode 16 or later with Swift Testing, CocoaPods, and an iOS 16.2 or later destination.
2. From the repository root, run `pod install` and then `open "Zakat Ramadan.xcworkspace"`.
3. For development, use a separate Firebase project. Register the app's bundle identifier, place its matching `GoogleService-Info.plist` in `Zakat Ramadan/`, enable anonymous authentication, and create a Firestore database. Configure App Check for App Attest. The app uses the App Attest provider at startup.
4. Select the **Zakat Ramadan** scheme and press **⌘R**. Use a supported physical device for camera scanning and App Attest. Manual entry is available if scanning fails.

Use synthetic records during development. The trash button on the list screen deletes all records in the shared collection after confirmation. Check the Firebase project before using it.

## Code map

| Location under Zakat Ramadan | Responsibility |
| --- | --- |
| Resources | AppDelegate starts Firebase. SceneDelegate creates the window and loads the splash XIB. |
| Model | PersonRecord, national ID normalization and validation, and parsing of recognized card text. |
| View | Screen XIBs, the reusable ListTableViewCell and its XIB, assets, launch screen, and loading indicator layout. |
| Controller | SplashViewController opens AddPersonVC inside a navigation controller. AddPersonVC pushes PersonListVC, which registers the cell and manages the table. IDCardScanner handles VisionKit and camera access. |
| Service | FirebaseService configures Firebase, signs in anonymously, and handles Firestore reads, transactions, and deletes. |

## Data and duplicate handling

The app uses the shared Firestore collection `people`. Each document contains two strings, `name` and `idnumber`. IDs stay strings to preserve leading zeros. Manual submission requires 14 decimal digits. This checks format only. Scanned text can also contain spaces between digits.

New IDs are normalized to ASCII. The document key is the Base64 encoding of the ID's UTF-8 bytes with slash characters replaced by underscores. A transaction checks the ASCII, Arabic-Indic, and Eastern Arabic-Indic keys before inserting. The list loads in name order. Bulk deletion uses batches of up to 500 documents, so earlier batches can succeed if a later one fails.

National IDs are sensitive. Document keys are reversible, and records are shared across users. Review Firestore access rules before using real data. Anonymous authentication alone does not establish who should be allowed to read or delete records.

## Unit tests

Open the workspace, select **Zakat Ramadan** and an iOS simulator, then press **⌘U**. Open the Test navigator with **⌘6** to run individual cases.

The hostless **ZakatRamadanTests** target compiles the same model and parser files as the app. Swift Testing covers digit normalization, leading zeros, invalid lengths and characters, legacy lookup keys, scanned ID candidates, and name parsing. It requires no Firebase credentials or camera access.

For manual integration checks, use a development database. Add a synthetic record, try the same ID with Arabic-Indic digits, and verify that the duplicate is rejected. Open the list, check the count, cancel a deletion, then delete only the synthetic record and verify the updated count.
