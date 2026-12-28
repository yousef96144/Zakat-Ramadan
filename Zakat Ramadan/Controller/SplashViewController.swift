import UIKit

final class SplashViewController: UIViewController {
    private var transitionTask: Task<Void, Never>?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard transitionTask == nil else { return }

        transitionTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled, let self,
                  let window = view.window else { return }

            let home = AddPersonVC(nibName: "AddPersonVC", bundle: nil)
            window.rootViewController = UINavigationController(rootViewController: home)
        }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        transitionTask?.cancel()
        transitionTask = nil
    }
}
