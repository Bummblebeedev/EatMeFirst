import SwiftUI
import VisionKit

/// Live camera scanner. Point at a package and the date appears in a glass pill.
struct DateScannerView: View {
    var onFound: (ExpiryDateParser.Result) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var result: ExpiryDateParser.Result?
    @State private var failed = false

    var body: some View {
        LiveScanner(result: $result, failed: $failed)
            .ignoresSafeArea()
            .overlay(alignment: .topLeading) {
                Button("Close", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.glass).controlSize(.large).buttonBorderShape(.circle)
                    .padding()
            }
            .overlay(alignment: .bottom) {
                VStack(spacing: 14) {
                    if let result {
                        Text(result.date.formatted(date: .long, time: .omitted))
                            .font(.system(.title, design: .rounded, weight: .bold))
                        Button { onFound(result); dismiss() } label: {
                            Text("Use This Date").font(.headline).frame(maxWidth: .infinity)
                        }
                        .prominentGlass().controlSize(.large)
                    } else {
                        Label(failed ? "The camera couldn't start" : "Point at the date on the package",
                              systemImage: failed ? "exclamationmark.triangle" : "text.viewfinder")
                            .font(.headline)
                    }
                }
                .padding(22)
                .frame(maxWidth: .infinity)
                .glassEffect(.regular, in: .rect(cornerRadius: 32))
                .padding()
                .animation(.smooth, value: result)
            }
            .sensoryFeedback(.selection, trigger: result)
    }
}

private struct LiveScanner: UIViewControllerRepresentable {
    @Binding var result: ExpiryDateParser.Result?
    @Binding var failed: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let scanner = DataScannerViewController(recognizedDataTypes: [.text()], qualityLevel: .accurate,
                                                recognizesMultipleItems: true, isHighFrameRateTrackingEnabled: false,
                                                isHighlightingEnabled: true)
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ scanner: DataScannerViewController, context: Context) {
        guard !scanner.isScanning, !failed else { return }
        do { try scanner.startScanning() }
        catch { Task { @MainActor in failed = true } }
    }

    static func dismantleUIViewController(_ scanner: DataScannerViewController, coordinator: Coordinator) {
        scanner.stopScanning()
    }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let parent: LiveScanner
        init(_ parent: LiveScanner) { self.parent = parent }

        func dataScanner(_ s: DataScannerViewController, didAdd added: [RecognizedItem], allItems: [RecognizedItem]) { read(allItems) }
        func dataScanner(_ s: DataScannerViewController, didUpdate updated: [RecognizedItem], allItems: [RecognizedItem]) { read(allItems) }
        func dataScanner(_ s: DataScannerViewController, becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable) {
            parent.failed = true
        }

        private func read(_ items: [RecognizedItem]) {
            let text = items.compactMap { item -> String? in
                if case .text(let text) = item { return text.transcript }
                return nil
            }.joined(separator: "\n")
            if let found = ExpiryDateParser().parse(text), found != parent.result { parent.result = found }
        }
    }
}
