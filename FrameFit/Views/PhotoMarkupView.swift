//
//  PhotoMarkupView.swift  (Screen 08 — Photo Markup)
//  FrameFit
//
//  Attach photos of the opening (camera or library) and drop draggable
//  size-label annotations on the exact spot. Image blobs live in PhotoStore;
//  annotations live in the model. iOS 14 safe (PHPicker + PhotoStore).
//

import SwiftUI

/// One sheet binding for the whole screen (iOS 14 only honours a single
/// `.sheet` per view), carrying which sheet to present.
private enum PhotoSheet: Identifiable {
    case camera, library, edit(UUID)
    var id: String {
        switch self {
        case .camera: return "camera"
        case .library: return "library"
        case .edit(let id): return id.uuidString
        }
    }
}

struct PhotoMarkupView: View {
    @EnvironmentObject var store: AppStore
    let openingID: UUID

    @State private var showSource = false
    @State private var sheet: PhotoSheet?

    private var opening: Opening? { store.opening(openingID) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                ActionButton(title: "Attach Photo", systemImage: "camera.fill") { showSource = true }

                if let o = opening {
                    if o.photos.isEmpty {
                        CardView {
                            EmptyStateView(systemImage: "photo.on.rectangle.angled",
                                           title: "No photos yet",
                                           message: "Attach a photo of the opening, then drop size labels on it.")
                        }
                    }
                    ForEach(o.photos.reversed()) { photo in
                        Button(action: { sheet = .edit(photo.id) }) {
                            photoCard(photo)
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
            }
            .padding(Theme.Space.m)
            .padding(.bottom, 120)
        }
        .draftingScreen(showFrame: false)
        .navigationBarTitle("Photo Markup", displayMode: .inline)
        .actionSheet(isPresented: $showSource) {
            ActionSheet(title: Text("Add a photo"), buttons: [
                .default(Text("Take Photo")) { sheet = .camera },
                .default(Text("Choose from Library")) { sheet = .library },
                .cancel()
            ])
        }
        .sheet(item: $sheet) { which in
            switch which {
            case .camera: CameraPicker { handle($0) }
            case .library: PhotoLibraryPicker { handle($0) }
            case .edit(let id): PhotoAnnotateView(openingID: openingID, photoID: id).environmentObject(store)
            }
        }
    }

    private func photoCard(_ photo: PhotoMarkup) -> some View {
        CardView {
            VStack(alignment: .leading, spacing: 10) {
                ZStack(alignment: .topLeading) {
                    if let img = PhotoStore.shared.loadImage(named: photo.imageFileName) {
                        Image(uiImage: img).resizable().aspectRatio(contentMode: .fill)
                            .frame(height: 200).clipped()
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s))
                            .overlay(pinsOverlay(photo))
                    } else {
                        RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt).frame(height: 200)
                            .overlay(Image(systemName: "photo").foregroundColor(Theme.textSecondary))
                    }
                }
                HStack {
                    Text(photo.caption.isEmpty ? "Tap to add labels" : photo.caption)
                        .font(Theme.body()).foregroundColor(photo.caption.isEmpty ? Theme.textSecondary : Theme.textPrimary)
                    Spacer()
                    TagChip(text: "\(photo.annotations.count) labels", color: Theme.accent)
                    Image(systemName: "pencil").foregroundColor(Theme.accent)
                }
            }
        }
    }

    private func pinsOverlay(_ photo: PhotoMarkup) -> some View {
        GeometryReader { geo in
            ForEach(photo.annotations) { a in
                annotationChip(a.text)
                    .position(x: geo.size.width * CGFloat(a.x), y: geo.size.height * CGFloat(a.y))
            }
        }
    }

    private func annotationChip(_ text: String) -> some View {
        Text(text.isEmpty ? "•" : text)
            .font(Theme.mono(11)).foregroundColor(.white)
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background(Capsule().fill(Theme.accent))
            .overlay(Capsule().stroke(Color.white, lineWidth: 1))
    }

    private func handle(_ image: UIImage) {
        guard var o = store.opening(openingID), let name = PhotoStore.shared.save(image) else { return }
        let photo = PhotoMarkup(imageFileName: name, annotations: [], caption: "", createdAt: Date())
        o.photos.append(photo)
        store.updateOpening(o)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { sheet = .edit(photo.id) }
    }
}

// MARK: - Annotate editor

struct PhotoAnnotateView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode
    let openingID: UUID
    let photoID: UUID

    @State private var annotations: [PhotoAnnotation] = []
    @State private var caption = ""
    @State private var primed = false

    private var photo: PhotoMarkup? { store.opening(openingID)?.photos.first { $0.id == photoID } }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    Text("Tap a pin and drag it onto the measurement. Edit the label text below.")
                        .font(Theme.caption()).foregroundColor(Theme.textSecondary)

                    GeometryReader { geo in
                        ZStack {
                            if let img = PhotoStore.shared.loadImage(named: photo?.imageFileName) {
                                Image(uiImage: img).resizable().aspectRatio(contentMode: .fit)
                                    .frame(width: geo.size.width)
                            } else {
                                RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt)
                            }
                            ForEach(annotations) { a in
                                draggablePin(a, in: geo.size)
                            }
                        }
                    }
                    .frame(height: 300)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s))

                    ActionButton(title: "Add Label", systemImage: "plus.circle") { addLabel() }

                    LabeledField(label: "Caption", text: $caption, placeholder: "e.g. North window, view from inside")

                    if !annotations.isEmpty {
                        CardView {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(title: "Labels", systemImage: "tag.fill")
                                ForEach(Array(annotations.enumerated()), id: \.element.id) { idx, a in
                                    HStack {
                                        TextField("e.g. 1450", text: Binding(
                                            get: { annotations[idx].text },
                                            set: { annotations[idx].text = $0 }))
                                            .font(Theme.body()).foregroundColor(Theme.textPrimary)
                                            .padding(8)
                                            .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                                        Button(action: { annotations.remove(at: idx) }) {
                                            Image(systemName: "trash").foregroundColor(Theme.danger)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    HStack(spacing: 12) {
                        ActionButton(title: "Save", systemImage: "checkmark") { save() }
                        ActionButton(title: "Delete Photo", systemImage: "trash", kind: .danger) { deletePhoto() }
                    }
                }
                .padding(Theme.Space.m)
            }
            .draftingScreen(showFrame: false)
            .navigationBarTitle("Photo Labels", displayMode: .inline)
            .navigationBarItems(trailing: Button("Close") { presentationMode.wrappedValue.dismiss() }.foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            guard !primed, let p = photo else { return }
            annotations = p.annotations; caption = p.caption; primed = true
        }
    }

    private func draggablePin(_ a: PhotoAnnotation, in size: CGSize) -> some View {
        let idx = annotations.firstIndex { $0.id == a.id }
        return Text(a.text.isEmpty ? "•" : a.text)
            .font(Theme.mono(12)).foregroundColor(.white)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background(Capsule().fill(Theme.accent))
            .overlay(Capsule().stroke(Color.white, lineWidth: 1.5))
            .position(x: size.width * CGFloat(a.x), y: size.height * CGFloat(a.y))
            .gesture(DragGesture().onChanged { v in
                guard let i = idx else { return }
                annotations[i].x = Double(min(max(v.location.x / size.width, 0), 1))
                annotations[i].y = Double(min(max(v.location.y / size.height, 0), 1))
            })
    }

    private func addLabel() {
        withAnimation { annotations.append(PhotoAnnotation(x: 0.5, y: 0.5, text: "size")) }
    }

    private func save() {
        guard var o = store.opening(openingID),
              let i = o.photos.firstIndex(where: { $0.id == photoID }) else {
            presentationMode.wrappedValue.dismiss(); return
        }
        o.photos[i].annotations = annotations
        o.photos[i].caption = caption
        store.updateOpening(o)
        UIApplication.shared.dismissKeyboard()
        presentationMode.wrappedValue.dismiss()
    }

    private func deletePhoto() {
        guard var o = store.opening(openingID),
              let i = o.photos.firstIndex(where: { $0.id == photoID }) else {
            presentationMode.wrappedValue.dismiss(); return
        }
        PhotoStore.shared.delete(named: o.photos[i].imageFileName)
        o.photos.remove(at: i)
        store.updateOpening(o)
        presentationMode.wrappedValue.dismiss()
    }
}
