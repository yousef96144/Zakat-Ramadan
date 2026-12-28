import UIKit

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
