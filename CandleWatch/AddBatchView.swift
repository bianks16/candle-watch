//
//  AddBatchView.swift
//  CandleWatch
//
//  Screen 02 — set a new batch: species, date, egg count, source, marking,
//  candling days. Validates and persists, scheduling reminders on save.
//

import SwiftUI

struct AddBatchView: View {
    @EnvironmentObject private var data: AppData
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var notifications: NotificationManager
    @Environment(\.palette) private var p
    @Environment(\.presentationMode) private var presentation

    // Optional existing batch to edit
    var editing: Batch? = nil

    @State private var name = ""
    @State private var species: Species = .chicken
    @State private var setDate = Date()
    @State private var eggCount = 12
    @State private var source: IncubationSource = .incubator
    @State private var sourceName = ""
    @State private var marking = ""
    @State private var notes = ""
    @State private var useStandardDays = true
    @State private var customDays: [Int] = [7, 14, 18]
    @State private var newDay = 10
    @State private var showSaved = false

    private var canSave: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty && eggCount >= 1 }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    LabeledField(label: "Batch name", placeholder: "e.g. Spring set", text: $name)

                    // Species
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Species").font(AppFont.headline(14)).foregroundColor(p.textSecondary)
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96))], spacing: 8) {
                                ForEach(Species.allCases) { s in
                                    speciesChip(s)
                                }
                            }
                            Text("\(species.incubationDays)-day incubation · lockdown day \(species.lockdownDay)")
                                .font(AppFont.body(12)).foregroundColor(p.gold)
                        }
                    }

                    // Date + count
                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Text("Set date").font(AppFont.body(15)).foregroundColor(p.textPrimary)
                                Spacer()
                                DatePicker("", selection: $setDate, displayedComponents: .date)
                                    .labelsHidden().accentColor(p.gold)
                            }
                            Divider().background(p.divider)
                            StepperRow(label: "Egg count", value: $eggCount, range: 1...500)
                        }
                    }

                    // Source
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Incubation").font(AppFont.headline(14)).foregroundColor(p.textSecondary)
                            HStack(spacing: 10) {
                                ForEach(IncubationSource.allCases) { s in
                                    sourceChip(s)
                                }
                            }
                            LabeledField(label: source == .incubator ? "Incubator model" : "Hen name",
                                         placeholder: source == .incubator ? "e.g. Brinsea" : "e.g. Henrietta",
                                         text: $sourceName)
                            LabeledField(label: "Egg marking", placeholder: "e.g. pencil X / set date", text: $marking)
                        }
                    }

                    // Candling days
                    Card {
                        VStack(alignment: .leading, spacing: 12) {
                            Toggle(isOn: $useStandardDays.animation()) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Standard candling days").font(AppFont.headline(15)).foregroundColor(p.textPrimary)
                                    Text("Days \(species.defaultCandlingDays.map(String.init).joined(separator: " / "))")
                                        .font(AppFont.body(12)).foregroundColor(p.textSecondary)
                                }
                            }
                            .toggleStyle(SwitchToggleStyle(tint: p.gold))

                            if !useStandardDays {
                                Divider().background(p.divider)
                                if customDays.isEmpty {
                                    Text("Add at least one checkpoint.").font(AppFont.body(12)).foregroundColor(p.textMuted)
                                } else {
                                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 72))], spacing: 8) {
                                        ForEach(customDays.sorted(), id: \.self) { d in
                                            Button(action: { Haptics.tap(); customDays.removeAll { $0 == d } }) {
                                                HStack(spacing: 4) {
                                                    Text("Day \(d)").font(AppFont.headline(13))
                                                    Image(systemName: "xmark.circle.fill").font(.system(size: 11))
                                                }
                                                .foregroundColor(p.gold)
                                                .padding(.horizontal, 10).padding(.vertical, 7)
                                                .background(Capsule().fill(p.gold.opacity(0.15)))
                                            }.buttonStyle(PlainButtonStyle())
                                        }
                                    }
                                }
                                StepperRow(label: "Add day", value: $newDay, range: 1...max(1, species.incubationDays - 1))
                                ChipButton(title: "Add checkpoint", icon: "plus") {
                                    if !customDays.contains(newDay) { customDays.append(newDay); customDays.sort() }
                                }
                            }
                        }
                    }

                    // Notes
                    Card {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Notes").font(AppFont.headline(13)).foregroundColor(p.textSecondary)
                            ThemedTextEditor(text: $notes, minHeight: 70)
                        }
                    }

                    PrimaryButton(title: editing == nil ? "Set Batch" : "Save Changes",
                                  icon: "checkmark.circle.fill", enabled: canSave) {
                        save()
                    }

                    if showSaved {
                        Label("Saved", systemImage: "checkmark.circle.fill")
                            .font(AppFont.headline(14)).foregroundColor(p.green)
                    }
                }
                .padding(16)
            }
            .background(ScreenBackground())
            .navigationTitle(editing == nil ? "Add Batch" : "Edit Batch")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { presentation.wrappedValue.dismiss() }
                        .foregroundColor(p.textSecondary)
                }
            }
            .onAppear(perform: loadEditing)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func speciesChip(_ s: Species) -> some View {
        Button(action: {
            Haptics.tap()
            species = s
            if useStandardDays { customDays = s.defaultCandlingDays }
        }) {
            HStack(spacing: 6) {
                Text(s.emoji)
                Text(s.label).font(AppFont.headline(13))
            }
            .foregroundColor(s == species ? p.onGold : p.textPrimary)
            .padding(.horizontal, 12).padding(.vertical, 9)
            .background(Capsule().fill(s == species ? p.gold : p.bgSoft))
            .overlay(Capsule().stroke(s == species ? Color.clear : p.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func sourceChip(_ s: IncubationSource) -> some View {
        Button(action: { Haptics.tap(); source = s }) {
            HStack(spacing: 6) {
                Image(systemName: s.icon)
                Text(s.label).font(AppFont.headline(14))
            }
            .foregroundColor(s == source ? p.onGold : p.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 12).fill(s == source ? p.gold : p.bgSoft))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(s == source ? Color.clear : p.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func loadEditing() {
        guard let b = editing else {
            species = settings.defaultSpecies
            customDays = settings.defaultCandlingDays
            useStandardDays = (customDays == species.defaultCandlingDays)
            eggCount = settings.onboardEggCount
            return
        }
        name = b.name; species = b.species; setDate = b.setDate; eggCount = b.eggCount
        source = b.source; sourceName = b.sourceName; marking = b.marking; notes = b.notes
        customDays = b.candlingDays
        useStandardDays = (b.candlingDays == b.species.defaultCandlingDays)
    }

    private func save() {
        let days = useStandardDays ? species.defaultCandlingDays : customDays.sorted()
        if var b = editing {
            b.name = name.trimmingCharacters(in: .whitespaces)
            b.species = species; b.setDate = setDate
            b.source = source; b.sourceName = sourceName; b.marking = marking; b.notes = notes
            b.candlingDays = days
            // Adjust egg array length if the count changed.
            if eggCount != b.eggCount { b.eggs = resizedEggs(b.eggs, to: eggCount) ; b.eggCount = eggCount }
            data.updateBatch(b, settings: settings, notifications: notifications)
        } else {
            let b = Batch(name: name.trimmingCharacters(in: .whitespaces),
                          species: species, setDate: setDate, eggCount: eggCount,
                          candlingDays: days, eggColor: settings.defaultEggColor,
                          source: source, sourceName: sourceName, marking: marking, notes: notes)
            data.addBatch(b, settings: settings, notifications: notifications)
        }
        Haptics.success()
        withAnimation { showSaved = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            presentation.wrappedValue.dismiss()
        }
    }

    private func resizedEggs(_ eggs: [EggRecord], to count: Int) -> [EggRecord] {
        var result = eggs
        if count > result.count {
            for n in (result.count + 1)...count { result.append(EggRecord(number: n)) }
        } else if count < result.count {
            result = Array(result.prefix(count))
        }
        return result
    }
}

// MARK: - Themed multiline editor (iOS 14 safe)

struct ThemedTextEditor: View {
    @Environment(\.palette) private var p
    @Binding var text: String
    var minHeight: CGFloat = 80

    var body: some View {
        TextEditor(text: $text)
            .font(AppFont.body(15))
            .foregroundColor(p.textPrimary)
            .frame(minHeight: minHeight)
            .padding(8)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(p.bgSoft)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.border, lineWidth: 1))
            )
            .onAppear { UITextView.appearance().backgroundColor = .clear }
    }
}
