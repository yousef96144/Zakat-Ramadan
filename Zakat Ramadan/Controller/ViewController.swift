//
//  ViewController.swift
//  Zakat Ramadan
//
//  Created by yousef Elaidy on 09/02/2024.
//

import UIKit
class ViewController: UIViewController {
    @IBOutlet weak var Name: UITextField!
    @IBOutlet weak var IDNumber: UITextField!
    @IBOutlet weak var ValidationLabel: UILabel!

    private let idCardScanner = IDCardScanner()
    private var isScanning = false
    private var isSaving = false
    private let loader = UIActivityIndicatorView(style: .large)
    private var duplicateCheck: Task<Void, Never>?

    override func viewDidLoad() {
        super.viewDidLoad()
        loader.installCentered(in: view)
        view.gestureRecognizers = .none
        let dismissKeyboardTap = UITapGestureRecognizer(target: self, action: #selector(dismissMyKeyboard))
        dismissKeyboardTap.cancelsTouchesInView = false
        view.addGestureRecognizer(dismissKeyboardTap)
        IDNumber.addTarget(self, action: #selector(textFieldDidChange(_:)), for: .editingChanged)
    }

    @IBAction func scanIDCard(_ sender: UIButton) {
        scan(.idNumber, into: IDNumber, using: sender)
    }

    @IBAction func scanName(_ sender: UIButton) {
        scan(.name, into: Name, using: sender)
    }

    private func scan(_ field: IDCardScanner.Field, into textField: UITextField, using sender: UIButton) {
        guard !isSaving, !isScanning else { return }
        isScanning = true
        sender.isEnabled = false
        view.endEditing(true)

        Task {
            await idCardScanner.scan(field, from: self) { [weak self, weak sender, weak textField] value in
                sender?.isEnabled = true
                guard let self else { return }
                isScanning = false
                guard let textField else { return }

                if let value {
                    ValidationLabel.text = ""
                    textField.text = value
                    textField.sendActions(for: .editingChanged)
                } else {
                    duplicateCheck?.cancel()
                    ValidationLabel.text = field == .name
                        ? "تعذّرت قراءة الاسم. أدخله يدويًا."
                        : "تعذّرت قراءة الرقم. أدخله يدويًا."
                    textField.becomeFirstResponder()
                }
            }
        }
    }

    @IBAction func AddPerson(_ sender: Any) {
        guard !isSaving else { return }
        view.endEditing(true)
        duplicateCheck?.cancel()
        guard let name = Name.text, let idNumber = NationalID.normalized(IDNumber.text ?? ""), idNumber.count == 14 else {
            ValidationLabel.text = "ادخل رقم المستخدم صحيحا"
            return
        }

        IDNumber.text = idNumber
        isSaving = true
        loader.startAnimating()
        Name.isEnabled = false
        IDNumber.isEnabled = false
        ValidationLabel.text = ""

        Task {
            defer {
                isSaving = false
                loader.stopAnimating()
                Name.isEnabled = true
                IDNumber.isEnabled = true
            }

            do {
                guard try await PersonStore.shared.add(name: name, idNumber: idNumber) else {
                    ValidationLabel.text = "هذا المستخدم موجود بالفعل"
                    return
                }
                Name.text = ""
                IDNumber.text = ""
                let alert = UIAlertController(
                    title: "تمت الإضافة",
                    message: "تمت إضافة المستخدم بنجاح.",
                    preferredStyle: .alert
                )
                alert.addAction(UIAlertAction(title: "حسنًا", style: .default))
                present(alert, animated: true)
            } catch {
                ValidationLabel.text = "تعذر حفظ المستخدم. حاول مرة أخرى."
            }
        }
    }

    @objc func dismissMyKeyboard() {
        view.endEditing(true)
    }

    @objc private func textFieldDidChange(_ textField: UITextField) {
        duplicateCheck?.cancel()
        ValidationLabel.text = ""
        guard let text = textField.text, let idNumber = NationalID.normalized(text) else { return }
        if text != idNumber {
            textField.text = idNumber
        }
        guard idNumber.count == 14 else { return }

        duplicateCheck = Task { [weak self] in
            let exists = try? await PersonStore.shared.contains(idNumber: idNumber)
            guard !Task.isCancelled, exists == true else { return }
            self?.ValidationLabel.text = "هذا المستخدم موجود بالفعل"
        }
    }
}

extension ViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == Name {
            IDNumber.becomeFirstResponder()
        }
        return true
    }
}
extension UIActivityIndicatorView {
    func installCentered(in view: UIView) {
        translatesAutoresizingMaskIntoConstraints = false
        hidesWhenStopped = true
        view.addSubview(self)
        NSLayoutConstraint.activate([
            centerXAnchor.constraint(equalTo: view.centerXAnchor),
            centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }
}
