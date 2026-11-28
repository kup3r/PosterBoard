import SwiftUI

struct WalletCardStudioView: View {
    @AppStorage("walletStudio.issuer") private var issuer = "My Bank"
    @AppStorage("walletStudio.title") private var cardTitle = "Custom Card"
    @AppStorage("walletStudio.palette") private var paletteID = "midnight"

    private let palettes: [CardPalette] = [
        .init(id: "midnight", name: "Midnight", colors: [.black, Color(red: 0.12, green: 0.16, blue: 0.30)]),
        .init(id: "ocean", name: "Ocean", colors: [Color(red: 0.02, green: 0.35, blue: 0.55), Color(red: 0.12, green: 0.72, blue: 0.76)]),
        .init(id: "violet", name: "Violet", colors: [Color(red: 0.25, green: 0.12, blue: 0.48), Color(red: 0.65, green: 0.28, blue: 0.72)]),
        .init(id: "forest", name: "Forest", colors: [Color(red: 0.04, green: 0.25, blue: 0.19), Color(red: 0.35, green: 0.55, blue: 0.30)]),
        .init(id: "sunset", name: "Sunset", colors: [Color(red: 0.75, green: 0.20, blue: 0.20), Color(red: 0.98, green: 0.55, blue: 0.22)]),
        .init(id: "silver", name: "Silver", colors: [Color(red: 0.25, green: 0.29, blue: 0.34), Color(red: 0.63, green: 0.68, blue: 0.73)])
    ]

    private var selectedPalette: CardPalette {
        palettes.first(where: { $0.id == paletteID }) ?? palettes[0]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Card Studio")
                        .font(.largeTitle.bold())
                    Text("Create and save a local design concept for your bank card.")
                        .foregroundStyle(.secondary)
                }

                cardPreview

                VStack(alignment: .leading, spacing: 14) {
                    Text("Card details").font(.headline)
                    TextField("Bank / issuer", text: $issuer)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.words)
                    TextField("Card title", text: $cardTitle)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.words)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Appearance").font(.headline)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(palettes) { palette in
                            Button {
                                paletteID = palette.id
                            } label: {
                                VStack(spacing: 7) {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(LinearGradient(colors: palette.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                                        .frame(height: 58)
                                        .overlay {
                                            if paletteID == palette.id {
                                                Image(systemName: "checkmark")
                                                    .font(.title3.bold())
                                                    .foregroundStyle(.white)
                                            }
                                        }
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(paletteID == palette.id ? Color.primary : Color.clear, lineWidth: 2)
                                        }
                                    Text(palette.name)
                                        .font(.caption)
                                        .foregroundStyle(.primary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Button(role: .destructive) {
                    issuer = "My Bank"
                    cardTitle = "Custom Card"
                    paletteID = "midnight"
                } label: {
                    Label("Reset design", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Label {
                    Text("This is only a local preview. iOS does not provide third-party apps with an API to replace the artwork of an existing Apple Pay payment card. Your real card and payments are not modified.")
                } icon: {
                    Image(systemName: "info.circle")
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
            }
            .padding()
        }
        .navigationTitle("Card Studio")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var cardPreview: some View {
        let palette = selectedPalette
        return RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(LinearGradient(colors: palette.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .aspectRatio(1.586, contentMode: .fit)
            .overlay {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text(issuer.isEmpty ? "MY BANK" : issuer.uppercased())
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .lineLimit(1)
                        Spacer()
                        Image(systemName: "wave.3.right")
                            .font(.title2)
                    }
                    Spacer()
                    Image(systemName: "simcard")
                        .font(.system(size: 29))
                        .padding(.bottom, 12)
                    Text(cardTitle.isEmpty ? "CUSTOM CARD" : cardTitle.uppercased())
                        .font(.system(size: 19, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                    Spacer()
                    HStack(alignment: .bottom) {
                        Text("DESIGN PREVIEW")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .tracking(1.5)
                            .opacity(0.75)
                        Spacer()
                        Text("◉")
                            .font(.system(size: 28, weight: .bold))
                    }
                }
                .foregroundStyle(.white)
                .padding(22)
            }
            .shadow(color: .black.opacity(0.22), radius: 18, y: 10)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Local bank card design preview")
    }
}

private struct CardPalette: Identifiable {
    let id: String
    let name: String
    let colors: [Color]
}
