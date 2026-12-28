//
//  ListTableViewCell.swift
//  Zakat Ramadan
//
//  Created by yousef Elaidy on 13/02/2024.
//

import UIKit

protocol ListTableViewCellDelegate: AnyObject {
    func deletePerson(id:String)
}
class ListTableViewCell: UITableViewCell {

    static let identifier = "ListCell"
    
    @IBOutlet weak var idlabel: UILabel!
    
    @IBOutlet weak var idnumcard: UILabel!
    @IBOutlet weak var namelabel: UILabel!
    private weak var delegate: ListTableViewCellDelegate?
    private var id: String?
    
    func configure(delegate: ListTableViewCellDelegate, id: String, name: String, order: String){
        self.delegate = delegate
        self.id = id
        self.idnumcard.text = id
        self.namelabel.text = name
        idlabel.text = order
    }
    
    @IBAction func deleteDidPressed(_ sender: UIButton) {
        guard let id = id , let delegate = delegate else{return}
        delegate.deletePerson(id: id)
    }
    
}
