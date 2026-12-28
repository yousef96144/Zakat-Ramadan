import AVFoundation
import UIKit
import VisionKit

@MainActor
final class IDCardScanner: NSObject, DataScannerViewControllerDelegate {
    enum Field {
        case name
        case idNumber
    }

    private var scanner: DataScannerViewController?
    private var timeout: Task<Void, Never>?
    private var completion: ((String?) -> Void)?
    private var field: Field = .idNumber

    func scan(_ field: Field, from presenter: UIViewController, completion: @escaping (String?) -> Void) async {
        guard DataScannerViewController.isSupported,
              await AVCaptureDevice.requestAccess(for: .video),
              DataScannerViewController.isAvailable else {
            completion(nil)
            return
        }

        self.field = field
        let languages = field == .name
            ? DataScannerViewController.supportedTextRecognitionLanguages.filter { $0 == "ar" || $0.hasPrefix("ar-") }
            : []
        let scanner = DataScannerViewController(
            recognizedDataTypes: [.text(languages: languages)],
            qualityLevel: .accurate,
            recognizesMultipleItems: true,
            isGuidanceEnabled: false,
            isHighlightingEnabled: true
        )
        scanner.delegate = self
        let preview = makePreview(for: scanner)
        self.scanner = scanner
        self.completion = completion

        presenter.present(preview, animated: true) { [weak self] in
            self?.startScanning()
        }
    }

    private func makePreview(for scanner: DataScannerViewController) -> UIViewController {
        let preview = UIViewController()
        preview.modalPresentationStyle = .overFullScreen
        preview.modalTransitionStyle = .crossDissolve
        preview.view.backgroundColor = UIColor.black.withAlphaComponent(0.65)
        preview.view.accessibilityViewIsModal = true

        preview.addChild(scanner)
        let cameraView: UIView = scanner.view
        cameraView.translatesAutoresizingMaskIntoConstraints = false
        cameraView.backgroundColor = .black
        cameraView.layer.cornerRadius = 16
        cameraView.clipsToBounds = true
        preview.view.addSubview(cameraView)
        scanner.didMove(toParent: preview)

        let manualButton = UIButton(type: .system)
        manualButton.configuration = .filled()
        manualButton.configuration?.title = "إدخال يدوي"
        manualButton.translatesAutoresizingMaskIntoConstraints = false
        manualButton.addTarget(self, action: #selector(enterManually), for: .touchUpInside)
        preview.view.addSubview(manualButton)

        let instruction = UILabel()
        instruction.text = field == .name
            ? "ضع الاسم وحده داخل إطار الكاميرا"
            : "وجّه الكاميرا إلى الرقم القومي"
        instruction.font = .preferredFont(forTextStyle: .body)
        instruction.adjustsFontForContentSizeCategory = true
        instruction.textColor = .white
        instruction.textAlignment = .center
        instruction.numberOfLines = 0
        instruction.translatesAutoresizingMaskIntoConstraints = false
        preview.view.addSubview(instruction)

        let safeArea = preview.view.safeAreaLayoutGuide
        let preferredWidth = cameraView.widthAnchor.constraint(equalToConstant: 360)
        preferredWidth.priority = .defaultHigh
        let previewHeightRatio: CGFloat = field == .name ? 0.28 : 0.4
        NSLayoutConstraint.activate([
            cameraView.centerXAnchor.constraint(equalTo: safeArea.centerXAnchor),
            cameraView.centerYAnchor.constraint(equalTo: safeArea.centerYAnchor),
            cameraView.leadingAnchor.constraint(greaterThanOrEqualTo: safeArea.leadingAnchor, constant: 20),
            cameraView.trailingAnchor.constraint(lessThanOrEqualTo: safeArea.trailingAnchor, constant: -20),
            cameraView.heightAnchor.constraint(equalTo: cameraView.widthAnchor, multiplier: previewHeightRatio),
            preferredWidth,
            instruction.leadingAnchor.constraint(equalTo: cameraView.leadingAnchor),
            instruction.trailingAnchor.constraint(equalTo: cameraView.trailingAnchor),
            instruction.bottomAnchor.constraint(equalTo: cameraView.topAnchor, constant: -12),
            manualButton.topAnchor.constraint(equalTo: cameraView.bottomAnchor, constant: 16),
            manualButton.centerXAnchor.constraint(equalTo: cameraView.centerXAnchor),
            manualButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])
        return preview
    }

    private func startScanning() {
        do {
            guard let scanner else { return }
            try scanner.startScanning()
            restartTimeout()
        } catch {
            finish(with: nil)
        }
    }

    private func restartTimeout() {
        timeout?.cancel()
        timeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(20))
            guard !Task.isCancelled else { return }
            self?.finish(with: nil)
        }
    }

    func dataScanner(
        _ dataScanner: DataScannerViewController,
        didTapOn item: RecognizedItem
    ) {
        guard dataScanner === scanner, case .text(let text) = item else { return }
        if field == .name {
            if let name = Self.name(in: text.transcript) {
                finish(with: name)
            }
            return
        }
        let candidates = Self.idNumbers(in: text.transcript)
        guard candidates.count == 1, let number = candidates.first else { return }
        finish(with: number)
    }

    func dataScanner(
        _ dataScanner: DataScannerViewController,
        didAdd addedItems: [RecognizedItem],
        allItems: [RecognizedItem]
    ) {
        check(allItems)
    }

    func dataScanner(
        _ dataScanner: DataScannerViewController,
        didUpdate updatedItems: [RecognizedItem],
        allItems: [RecognizedItem]
    ) {
        check(allItems)
    }

    func dataScanner(
        _ dataScanner: DataScannerViewController,
        didRemove removedItems: [RecognizedItem],
        allItems: [RecognizedItem]
    ) {
        check(allItems)
    }

    func dataScanner(
        _ dataScanner: DataScannerViewController,
        becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable
    ) {
        finish(with: nil)
    }

    private func check(_ items: [RecognizedItem]) {
        let textItems = items.compactMap { item -> RecognizedItem.Text? in
            guard case .text(let text) = item else { return nil }
            return text
        }
        if field == .name {
            let names = Set(textItems.compactMap { Self.name(in: $0.transcript) })
            if names.count == 1, let name = names.first, name.contains(" ") {
                finish(with: name)
            }
            return
        }

        let candidates = Set(textItems.flatMap { Self.idNumbers(in: $0.transcript) })
        if candidates.isEmpty {
            let groupedCandidates = Self.adjacentIDNumbers(in: textItems)
            if groupedCandidates.count == 1, let number = groupedCandidates.first {
                finish(with: number)
            }
            return
        }
        guard candidates.count == 1, let number = candidates.first else { return }
        finish(with: number)
    }

    private static func name(in text: String) -> String? {
        let name = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard name.contains(where: \.isLetter),
              name.wholeMatch(of: #/[\p{L}\p{M}\p{Cf} .’'\-]+/#) != nil else { return nil }
        return name
    }

    private static func idNumbers(in text: String) -> [String] {
        let pattern = #/\p{Nd}[\p{Nd}\p{Zs}\p{Cf}]*/#
        return text.matches(of: pattern).compactMap { match in
            let digits = match.output.compactMap(\.wholeNumberValue)
            guard digits.count == 14 else { return nil }
            return digits.map { String($0) }.joined()
        }
    }

    private static func adjacentIDNumbers(in items: [RecognizedItem.Text]) -> Set<String> {
        let fragments = items.compactMap { item -> (digits: String, frame: CGRect)? in
            let text = item.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
            guard text.wholeMatch(of: #/[\p{Nd}\p{Zs}\p{Cf}]+/#) != nil else { return nil }
            let digits = text.compactMap(\.wholeNumberValue).map { String($0) }.joined()
            guard !digits.isEmpty else { return nil }
            let points = [item.bounds.topLeft, item.bounds.topRight, item.bounds.bottomLeft, item.bounds.bottomRight]
            let xs = points.map(\.x)
            let ys = points.map(\.y)
            guard let left = xs.min(), let right = xs.max(),
                  let top = ys.min(), let bottom = ys.max() else { return nil }
            return (digits, CGRect(x: left, y: top, width: right - left, height: bottom - top))
        }.sorted { $0.frame.minX < $1.frame.minX }

        var candidates = Set<String>()
        for first in fragments {
            let row = fragments.filter {
                abs($0.frame.midY - first.frame.midY) <= min($0.frame.height, first.frame.height) / 2
            }
            var digits = ""
            var previousFrame: CGRect?
            for fragment in row {
                if let previousFrame {
                    let gap = fragment.frame.minX - previousFrame.maxX
                    if gap < 0 || gap > max(previousFrame.height, fragment.frame.height) {
                        if digits.count == 14 { candidates.insert(digits) }
                        digits = ""
                    }
                }
                digits += fragment.digits
                previousFrame = fragment.frame
            }
            if digits.count == 14 { candidates.insert(digits) }
        }
        return candidates
    }

    @objc private func enterManually() {
        finish(with: nil)
    }

    private func finish(with result: String?) {
        guard let completion, let scanner else { return }
        self.completion = nil
        self.scanner = nil
        timeout?.cancel()
        timeout = nil
        scanner.stopScanning()
        scanner.parent?.dismiss(animated: true) {
            completion(result)
        }
    }
}
