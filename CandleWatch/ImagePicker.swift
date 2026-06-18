//
//  ImagePicker.swift
//  CandleWatch
//
//  UIImagePickerController wrapper for camera & photo-library capture, plus a
//  small reusable photo-thumbnail loader. iOS 14 safe (no PhotosPicker).
//

import SwiftUI
import UIKit

struct ImagePicker: UIViewControllerRepresentable {
    var sourceType: UIImagePickerController.SourceType = .photoLibrary
    var onImage: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        let available = UIImagePickerController.isSourceTypeAvailable(sourceType)
        picker.sourceType = available ? sourceType : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImage(image)
            }
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}

/// Loads a stored photo by filename and shows it, or a placeholder.
struct StoredPhotoView: View {
    @Environment(\.palette) private var p
    let file: String?
    var height: CGFloat = 160

    var body: some View {
        Group {
            if let file = file, let image = Persistence.loadPhoto(file) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    p.bgSoft
                    Image(systemName: "photo")
                        .font(.system(size: 28))
                        .foregroundColor(p.textMuted)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(p.border, lineWidth: 1))
    }
}

/// A small action sheet style source chooser that presents the camera or library.
struct PhotoCaptureButton: View {
    @Environment(\.palette) private var p
    var label: String = "Add photo"
    var onImage: (UIImage) -> Void

    @State private var showPicker = false
    @State private var source: UIImagePickerController.SourceType = .photoLibrary
    @State private var showChoice = false

    var body: some View {
        SecondaryButton(title: label, icon: "camera.fill") {
            showChoice = true
        }
        .actionSheet(isPresented: $showChoice) {
            ActionSheet(title: Text("Add photo"), buttons: [
                .default(Text("Take photo")) { source = .camera; showPicker = true },
                .default(Text("Choose from library")) { source = .photoLibrary; showPicker = true },
                .cancel()
            ])
        }
        .sheet(isPresented: $showPicker) {
            ImagePicker(sourceType: source, onImage: onImage)
        }
    }
}
