//
//  ListViewController.swift
//  Zakat Ramadan
//
//  Created by yousef Elaidy on 13/02/2024.
//

import UIKit
import CoreData
class ListViewController: UIViewController {

    let context=(UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext

    @IBOutlet weak var ListTableView: UITableView!
    @IBOutlet weak var totalLabel: UILabel!
    
    var list = [Persons]()

    override func viewDidLoad() {
        super.viewDidLoad()
        
        ListTableView.delegate = self
        ListTableView.dataSource = self
        loaddata()
    }
    
    @IBAction func rightBarButtonItem(_ sender: UIBarButtonItem) {
        self.showAlert()
    }
    
    
    func loaddata(with request:NSFetchRequest<Persons>=Persons.fetchRequest()){
        do{
            request.sortDescriptors=[NSSortDescriptor(key: "name", ascending: true)]
            list = try context.fetch(request)
            totalLabel.text = String(list.count)
            ListTableView.reloadData()

        }catch{
            print("fetching error!\(error)")

        }
    }
    
    func delete(byID idNumber: String) {
        let fetchRequest: NSFetchRequest<Persons> = Persons.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "idnumber == %@", idNumber)
        
        do {
            let results = try context.fetch(fetchRequest)
            if let personToDelete = results.first {
                context.delete(personToDelete)
                try context.save()
                loaddata()
            } else {
                print("No person found with id \(idNumber).")
            }
        } catch {
            print("Failed to delete person: \(error.localizedDescription)")
        }
    }

    
    func delete() {
        guard let persistentStoreCoordinator = context.persistentStoreCoordinator else{return}
           
           for entity in persistentStoreCoordinator.managedObjectModel.entities {
               let fetchRequest = NSFetchRequest<NSFetchRequestResult>(entityName: entity.name!)
               let deleteRequest = NSBatchDeleteRequest(fetchRequest: fetchRequest)
               
               do {
                   try context.execute(deleteRequest)
               } catch {
                   print("Failed to delete \(entity.name!): \(error.localizedDescription)")
               }
           }
           
           do {
               try context.save()
               loaddata()
               print("All Core Data entities deleted successfully")
           } catch {
               print("Failed to save after deletion: \(error.localizedDescription)")
           }
    }

}


extension ListViewController: UITableViewDelegate, UITableViewDataSource{
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        list.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
       let cell = tableView.dequeueReusableCell(withIdentifier: ListTableViewCell.identifier, for: indexPath) as! ListTableViewCell
        guard let id =  list[indexPath.row].idnumber , let name = list[indexPath.row].name   else{return cell}
        cell.configure(delegate: self, id: id, name: name, order: String(indexPath.row + 1))
        cell.backgroundColor = .white
        return cell
    }
    
    
}

extension ListViewController: deletePerson{
    
    func deletePerson(id: String) {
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
               self.delete(byID: id)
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
               self.delete()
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
