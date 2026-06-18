//
//  MarkerPhotoView.swift
//  CandleWatch
//
//  Screen 12 — through-light candling photos by day plus hatched-chick photos.
//  Add, caption, and delete; grouped into candling vs chicks.
//

import SwiftUI

struct MarkerPhotoView: View {
    @EnvironmentObject private var data: AppData
    @Environment(\.palette) private var p

    let batchId: UUID
    @State private var showAdd = false
    @State private var newImage: UIImage? = nil
    @State private var newDay = 7
    @State private var newCaption = ""
    @State private var isChick = false

    private var batch: Batch? { data.batch(batchId) }
    private var photos: [MarkerPhoto] { data.photos(for: batchId) }
    private var candlingPhotos: [MarkerPhoto] { photos.filter { !$0.isChick } }
    private var chickPhotos: [MarkerPhoto] { photos.filter { $0.isChick } }

    private let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                PhotoCaptureButton(label: "Add photo") { img in
                    newImage = img
                    newDay = batch.map { max(0, IncubationEngine.status(for: $0).currentDay) } ?? 7
                    showAdd = true
                }

                if photos.isEmpty {
                    EmptyHint(icon: "photo.on.rectangle.angled",
                              title: "No photos yet",
                              message: "Capture through-light candling shots and hatched chicks. They attach to this batch.")
                } else {
                    if !candlingPhotos.isEmpty {
                        SectionHeader(title: "CANDLING (\(candlingPhotos.count))")
                        grid(candlingPhotos)
                    }
                    if !chickPhotos.isEmpty {
                        SectionHeader(title: "CHICKS (\(chickPhotos.count))")
                        grid(chickPhotos)
                    }
                }
            }
            .padding(16)
        }
        .background(ScreenBackground())
        .navigationTitle("Photos")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAdd) { addSheet }
    }

    private func grid(_ items: [MarkerPhoto]) -> some View {
        LazyVGrid(columns: cols, spacing: 12) {
            ForEach(items) { photo in
                VStack(alignment: .leading, spacing: 6) {
                    ZStack(alignment: .topTrailing) {
                        StoredPhotoView(file: photo.file, height: 130)
                        Button(action: { Haptics.warning(); data.deletePhoto(photo) }) {
                            Image(systemName: "trash.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(p.red)
                                .background(Circle().fill(Color.black.opacity(0.4)))
                        }
                        .buttonStyle(PlainButtonStyle())
                        .padding(6)
                    }
                    Text(photo.isChick ? "Chick · \(photo.date.shortString)" : "Day \(photo.day) · \(photo.date.shortString)")
                        .font(AppFont.body(11)).foregroundColor(p.textSecondary)
                    if !photo.caption.isEmpty {
                        Text(photo.caption).font(AppFont.body(11)).foregroundColor(p.textMuted).lineLimit(2)
                    }
                }
            }
        }
    }

    private var addSheet: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 16) {
                    if let img = newImage {
                        Image(uiImage: img).resizable().scaledToFill()
                            .frame(height: 220).frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    Card {
                        VStack(alignment: .leading, spacing: 14) {
                            Toggle(isOn: $isChick) {
                                Text("Hatched chick photo").font(AppFont.body(15)).foregroundColor(p.textPrimary)
                            }.toggleStyle(SwitchToggleStyle(tint: p.gold))
                            if !isChick {
                                Divider().background(p.divider)
                                StepperRow(label: "Day", value: $newDay, range: 0...40)
                            }
                            LabeledField(label: "Caption", placeholder: "e.g. clear veins, big air cell", text: $newCaption)
                        }
                    }
                    PrimaryButton(title: "Save photo", icon: "checkmark.circle.fill") { save() }
                }
                .padding(16)
            }
            .background(ScreenBackground())
            .navigationTitle("Add Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { reset() }.foregroundColor(p.textSecondary)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func save() {
        guard let img = newImage, let file = Persistence.savePhoto(img) else { reset(); return }
        let photo = MarkerPhoto(batchId: batchId, day: isChick ? 0 : newDay, date: Date(),
                                file: file, caption: newCaption, isChick: isChick)
        data.addPhoto(photo)
        Haptics.success()
        reset()
    }

    private func reset() {
        newImage = nil; newCaption = ""; isChick = false; showAdd = false
    }
}
