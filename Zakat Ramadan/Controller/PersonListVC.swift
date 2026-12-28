//
//  PersonListVC.swift
//  Zakat Ramadan
//
//  Created by yousef Elaidy on 13/02/2024.
//

import UIKit
class PersonListVC: UIViewController {

    private var loadTask: Task<Void, Never>?
    private var isDeleting = false
    private let loader = UIActivityIndicatorView(style: .large)

    @IBOutlet weak var listTableView: UITableView!
    @IBOutlet weak var totalLabel: UILabel!
    
    private var list: [PersonRecord] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        
        loader.installCentered(in: view)
        navigationItem.title = "القائمة"
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .trash, target: self, action: #selector(rightBarButtonItem(_:))
        )
        let nib = UINib(nibName: "ListTableViewCell", bundle: nil)
        listTableView.register(nib, forCellReuseIdentifier: ListTableViewCell.identifier)
        listTableView.rowHeight = UITableView.automaticDimension
        listTableView.estimatedRowHeight = 116
        listTableView.delegate = self
        listTableView.dataSource = self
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
                let people = try await FirebaseService.shared.fetchPeople()
                guard !Task.isCancelled, let self else { return }
                list = people
                totalLabel.text = String(people.count)
                listTableView.reloadData()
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
                    try await FirebaseService.shared.delete(idNumber: idNumber)
                } else {
                    try await FirebaseService.shared.deleteAll()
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


extension PersonListVC: UITableViewDelegate, UITableViewDataSource{
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        list.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: ListTableViewCell.identifier, for: indexPath
        ) as? ListTableViewCell else {
            assertionFailure("Unexpected list cell type")
            return UITableViewCell()
        }
        let person = list[indexPath.row]
        cell.configure(delegate: self, id: person.idNumber, name: person.name, order: String(indexPath.row + 1))
        cell.backgroundColor = .white
        return cell
    }
    
    
}

extension PersonListVC: ListTableViewCellDelegate {
    
    func deletePerson(id: String) {
        guard loadTask == nil, !isDeleting else { return }
        showAlert(id: id)
    }
    
    
}


extension PersonListVC{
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
