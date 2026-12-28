//
//  ListViewController.swift
//  Zakat Ramadan
//
//  Created by yousef Elaidy on 13/02/2024.
//

import UIKit
class ListViewController: UIViewController {

    private var loadTask: Task<Void, Never>?
    private var isDeleting = false
    private let loader = UIActivityIndicatorView(style: .large)

    @IBOutlet weak var ListTableView: UITableView!
    @IBOutlet weak var totalLabel: UILabel!
    
    private var list: [PersonRecord] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        
        loader.installCentered(in: view)
        ListTableView.delegate = self
        ListTableView.dataSource = self
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadPeople()
    }
    
    @IBAction func rightBarButtonItem(_ sender: UIBarButtonItem) {
        guard loadTask == nil, !isDeleting else { return }
        self.showAlert()
    }
    
    
    private func loadPeople() {
        guard !isDeleting else { return }
        loadTask?.cancel()
        loader.startAnimating()
        loadTask = Task { [weak self] in
            defer {
                if !Task.isCancelled {
                    self?.loadTask = nil
                    self?.loader.stopAnimating()
                }
            }
            do {
                let people = try await PersonStore.shared.fetchPeople()
                guard !Task.isCancelled, let self else { return }
                list = people
                totalLabel.text = String(people.count)
                ListTableView.reloadData()
            } catch {
                guard !Task.isCancelled else { return }
                self?.showStorageError("تعذر تحميل القائمة. حاول مرة أخرى.")
            }
        }
    }

    private func deletePeople(idNumber: String? = nil) {
        guard !isDeleting else { return }
        isDeleting = true
        loader.startAnimating()

        Task {
            defer {
                isDeleting = false
                loadPeople()
            }

            do {
                if let idNumber {
                    try await PersonStore.shared.delete(idNumber: idNumber)
                } else {
                    try await PersonStore.shared.deleteAll()
                }
            } catch {
                showStorageError("تعذر إكمال الحذف. حاول مرة أخرى.")
            }
        }
    }

    private func showStorageError(_ message: String) {
        guard viewIfLoaded?.window != nil, presentedViewController == nil else { return }
        let alert = UIAlertController(title: "انتبه", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "موافق", style: .default))
        present(alert, animated: true)
    }
}


extension ListViewController: UITableViewDelegate, UITableViewDataSource{
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        list.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
       let cell = tableView.dequeueReusableCell(withIdentifier: ListTableViewCell.identifier, for: indexPath) as! ListTableViewCell
        let person = list[indexPath.row]
        cell.configure(delegate: self, id: person.idNumber, name: person.name, order: String(indexPath.row + 1))
        cell.backgroundColor = .white
        return cell
    }
    
    
}

extension ListViewController: deletePerson{
    
    func deletePerson(id: String) {
        guard loadTask == nil, !isDeleting else { return }
        showAlert(id: id)
    }
    
    
}


extension ListViewController{
    private func showAlert(id: String) {
           // Create the Alert Controller
           let alertController = UIAlertController(
               title: "انتبه",
               message: "\(id) هل انت متاكد من مسح هذا الاسم.",
               preferredStyle: .alert
           )
           
           // Add an Action for Dismissal
           let dismissAction = UIAlertAction(title: "موافق", style: .default) { _ in
               self.deletePeople(idNumber: id)
               print("OK button tapped")
           }
           
           // Add a Cancel Action
           let cancelAction = UIAlertAction(title: "الغاء", style: .cancel) { _ in
               print("Cancel button tapped")
           }
           
           // Add the actions to the alert
           alertController.addAction(dismissAction)
           alertController.addAction(cancelAction)
           
           // Present the alert
           self.present(alertController, animated: true, completion: nil)
       }
    
    private func showAlert() {
           // Create the Alert Controller
           let alertController = UIAlertController(
               title: "انتبه",
               message: "هل انت متاكد",
               preferredStyle: .alert
           )
           
           // Add an Action for Dismissal
           let dismissAction = UIAlertAction(title: "موافق", style: .default) { _ in
               self.deletePeople()
               print("OK button tapped")
           }
           
           // Add a Cancel Action
           let cancelAction = UIAlertAction(title: "الغاء", style: .cancel) { _ in
               print("Cancel button tapped")
           }
           
           // Add the actions to the alert
           alertController.addAction(dismissAction)
           alertController.addAction(cancelAction)
           
           // Present the alert
           self.present(alertController, animated: true, completion: nil)
       }
}
