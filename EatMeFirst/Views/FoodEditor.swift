import PhotosUI
import SwiftData
import SwiftUI
import VisionKit

struct FoodEditor: View {
    let item: FoodItem?
    let startScanning: Bool

    @AppStorage("theme") private var theme: AppTheme = .mono
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var date: Date
    @State private var place: StoragePlace
    @State private var pickedKind: FoodKind?
    @State private var alternative: Date?
    @State private var photo: PhotosPickerItem?
    @State private var message: String?
    @State private var reading = false
    @State private var showScanner = false
    @State private var showPhotos = false
    @State private var scanCount = 0
    @State private var didAppear = false
    @FocusState private var nameFocused: Bool

    init(item: FoodItem?, startScanning: Bool) {
        self.item = item
        self.startScanning = startScanning
        _name = State(initialValue: item?.name ?? "")
        _date = State(initialValue: item?.expiryDate ?? Calendar.current.date(byAdding: .day, value: 3, to: .now)!)
        _pickedKind = State(initialValue: item.flatMap { FoodKind(rawValue: $0.kindRaw) })
        _place = State(initialValue: item?.place ?? .fridge)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var emoji: String {
        if let item, item.name == trimmedName { return item.emoji }
        return EmojiGuesser.emoji(for: name)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 14) {
                        Text(emoji)
                            .font(.system(size: 76))
                            .frame(width: 132, height: 132)
                            .glassEffect(.regular, in: .circle)
                            .contentTransition(.opacity)
                            .animation(.smooth, value: emoji)
                            .accessibilityHidden(true)
                        TextField("Food name", text: $name)
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                            .textInputAutocapitalization(.words)
                            .submitLabel(.done)
                            .focused($nameFocused)
                    }
                    .frame(maxWidth: .infinity)
                }
                .listRowBackground(Color.clear)

                Group {
                Section {
                    DatePicker("Use by", selection: $date, displayedComponents: .date)
                    if let alternative {
                        Button {
                            let old = date
                            date = alternative
                            self.alternative = old
                        } label: {
                            Label("Or did it mean \(alternative.formatted(date: .long, time: .omitted))?",
                                  systemImage: "arrow.left.arrow.right")
                        }
                    }
                    if reading {
                        HStack { ProgressView(); Text("Reading the date…") }
                    } else if let message {
                        Text(message).font(.footnote).foregroundStyle(.secondary)
                    }
                    GlassEffectContainer(spacing: 10) {
                        VStack(spacing: 10) {
                            HStack(spacing: 10) {
                                Button(action: openScanner) {
                                    HStack(spacing: 8) { Image(systemName: "text.viewfinder"); Text("Scan") }.frame(maxWidth: .infinity)
                                }
                                .prominentGlass()
                                Button { showPhotos = true } label: {
                                    HStack(spacing: 8) { Image(systemName: "photo"); Text("Photo") }.frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.glass)
                            }
                            HStack(spacing: 10) {
                                quickDate("3 days", 3)
                                quickDate("1 week", 7)
                                quickDate("1 month", 30)
                            }
                        }
                        .controlSize(.large)
                    }
                    .padding(.vertical, 4)
                } footer: {
                    Text("Always check a scanned date against the package.")
                }

                Section {
                    Picker("Type", selection: Binding { pickedKind ?? .guess(for: name) } set: { pickedKind = $0 }) {
                        ForEach(FoodKind.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                } header: { Text("Type") } footer: {
                    Text("Suggested from the name. Change it if you disagree.")
                }

                Section("Keep in") {
                    Picker("Keep in", selection: $place) {
                        ForEach(StoragePlace.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                if let item {
                    Section {
                        Button("Mark as Eaten", systemImage: "checkmark") { finish(item, .eaten) }
                        Button("Mark as Wasted", systemImage: "trash") { finish(item, .wasted) }
                    }
                    Section {
                        Button("Delete Food", role: .destructive) { context.delete(item); dismiss() }
                            .frame(maxWidth: .infinity)
                    }
                }
                }
            }
            .scrollContentBackground(.hidden)
            .background { ThemeBackdrop() }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(item == nil ? "New Food" : "Edit Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", systemImage: "xmark") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", systemImage: "checkmark", action: save)
                        .disabled(trimmedName.isEmpty)
                }
            }
            .photosPicker(isPresented: $showPhotos, selection: $photo, matching: .images)
            .fullScreenCover(isPresented: $showScanner) {
                DateScannerView { apply($0) }
            }
            .task(id: photo) { await readPhoto() }
            .onAppear {
                // onAppear runs again when the camera closes; only act the first time.
                guard !didAppear else { return }
                didAppear = true
                if startScanning { openScanner() } else if item == nil { nameFocused = true }
            }
            .sensoryFeedback(.success, trigger: scanCount)
        }
        .tint(theme.accent)
    }

    private func quickDate(_ title: String, _ days: Int) -> some View {
        Button {
            date = Calendar.current.date(byAdding: .day, value: days, to: .now)!
            alternative = nil
            message = nil
        } label: {
            Text(title).font(.subheadline).lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
    }

    private func openScanner() {
        if DataScannerViewController.isSupported && DataScannerViewController.isAvailable {
            showScanner = true
        } else if DataScannerViewController.isSupported {
            // Opening the scanner lets iOS ask for camera access the first time.
            AVCaptureDevice.requestAccess(for: .video) { granted in
                Task { @MainActor in
                    if granted { showScanner = true }
                    else { message = "Camera access is off. Turn it on in Settings, or choose a photo." }
                }
            }
        } else {
            message = "Live scanning isn't available on this device. Choose a photo instead."
        }
    }

    private func readPhoto() async {
        guard let photo else { return }
        reading = true
        message = nil
        defer { reading = false }
        do {
            guard let data = try await photo.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
                message = "That photo couldn't be opened."
                return
            }
            let text = try await TextRecognizer.text(in: image)
            if let result = ExpiryDateParser().parse(text) { apply(result) }
            else { message = "No date found. Try a closer, sharper photo, or set it yourself." }
        } catch is CancellationError {
        } catch { message = "That photo couldn't be read. Try another one." }
    }

    private func apply(_ result: ExpiryDateParser.Result) {
        date = result.date
        alternative = result.alternative
        message = "Found \(result.date.formatted(date: .long, time: .omitted))."
        scanCount += 1
    }

    private func finish(_ item: FoodItem, _ status: FoodStatus) {
        dismiss()
        FoodFinisher.shared.finish(item, as: status)
    }

    private func save() {
        let chosen = emoji
        if let item {
            item.name = trimmedName
            item.emoji = chosen
            item.expiryDate = Calendar.current.startOfDay(for: date)
            item.place = place
            item.kindRaw = pickedKind?.rawValue ?? ""
        } else {
            let food = FoodItem(name: trimmedName, emoji: chosen, expiryDate: date, place: place)
            food.kindRaw = pickedKind?.rawValue ?? ""
            context.insert(food)
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        let wantsReminders = UserDefaults.standard.object(forKey: "remindersEnabled") as? Bool ?? true
        if wantsReminders {
            let context = context
            Task {
                _ = await ReminderScheduler.requestPermission()
                ReminderScheduler.refresh(items: (try? context.fetch(FetchDescriptor<FoodItem>())) ?? [])
            }
        }
        dismiss()
    }
}
