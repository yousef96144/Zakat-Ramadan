//
//  ViewController.swift
//  Zakat Ramadan
//
//  Created by yousef Elaidy on 09/02/2024.
//

import UIKit
import CoreData
class ViewController: UIViewController {

    @IBOutlet weak var Name: UITextField!
    
    @IBOutlet weak var IDNumber: UITextField!
    
    @IBOutlet weak var ValidationLabel: UILabel!
    
    
    let context=(UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext
    
    var personarray = [Persons]()
    var oneperson:Persons?
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.gestureRecognizers = .none
        view.addGestureRecognizer(UITapGestureRecognizer(
            target: self,
            action: #selector(dismissMyKeyboard)))
        IDNumber.addTarget(self, action: #selector(textFieldDidChange(_:)), for: .editingChanged)
    }

    @IBAction func AddPerson(_ sender: Any) {
       
        handlecoredata()
    }
    
    @objc func dismissMyKeyboard(){
    //endEditing causes the view (or one of its embedded text fields) to resign the first responder status.
    //In short- Dismiss the active keyboard.
    view.endEditing(true)
    }
    
    func handlecoredata(){
        Name.resignFirstResponder()
        IDNumber.resignFirstResponder()
        SearchData()
        
        if personarray.isEmpty{
            
            if let nametext=Name.text , let idnum = IDNumber.text , IDNumber.text?.count == 14 {
                let newperson=Persons(context: self.context)
                newperson.name=nametext
                newperson.idnumber = idnum
                //                newcategory.done=false
                self.personarray.append(newperson)
                self.saveditem()
                personarray.removeFirst()
                ValidationLabel.text = ""
                Name.text = ""
                IDNumber.text = ""
            }else{
                ValidationLabel.text = "ادخل رقم المستخدم صحيحا"

            }
        }else{
            ValidationLabel.text = "هذا المستخدم موجود بالفعل"
        }
    }
    
    func saveditem(){
        do{
            
           try context.save()
        }catch{
            print("error saving context\(error)")
        }

    }
    
    func SearchData(){
        let request : NSFetchRequest<Persons>=Persons.fetchRequest()
        let predicate=NSPredicate(format: "idnumber CONTAINS[cd] %@", IDNumber.text!)
        request.predicate = predicate
        
        do{
            personarray = try context.fetch(request)
               
        }catch{
            print("fetching error!\(error)")

        }
        
    }
    
   
}

extension ViewController: UITextFieldDelegate{
    
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == Name {
            IDNumber.becomeFirstResponder()
        }
        return true
    }
    @objc func textFieldDidChange(_ textField: UITextField) {
            if textField.text?.count == 14{
                SearchData()
                if !personarray.isEmpty{
                    ValidationLabel.text = "هذا المستخدم موجود بالفعل"
                }
            }else{
                ValidationLabel.text = ""

            }
      }
     
}
