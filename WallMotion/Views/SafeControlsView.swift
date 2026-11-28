import SwiftUI

/// Controls only WallMotion's own preferences. It deliberately does not modify iOS,
/// MobileGestalt, SpringBoard, device identity, or system configuration.
struct SafeControlsView: View {
    @AppStorage("wallmotion.autoplay") private var autoplay = true
    @AppStorage("wallmotion.haptics") private var haptics = true
    @AppStorage("wallmotion.showHints") private var showHints = true
    @AppStorage("wallmotion.darkPreview") private var darkPreview = true

    @State private var notice: String?
    @State private var showingResetConfirmation = false

    private let backupKey = "wallmotion.safeSettingsBackup"

    private struct Snapshot: Codable {
        let autoplay: Bool
        let haptics: Bool
        let showHints: Bool
        let darkPreview: Bool
    }

    private var hasBackup: Bool {
        UserDefaults.standard.data(forKey: backupKey) != nil
    }

    var body: some View {
        List {
            Section {
                Button {
                    saveBackup()
                    autoplay = true
                    haptics = true
                    showHints = true
                    darkPreview = true
                    notice = "Профиль WallMotion применён. Изменены только настройки приложения."
                } label: {
                    Label("Применить профиль WallMotion", systemImage: "checkmark.circle")
                }

                Button {
                    saveBackup()
                    notice = "Резервная копия текущих настроек приложения сохранена."
                } label: {
                    Label("Создать резервную копию", systemImage: "externaldrive")
                }

                Button {
                    restoreBackup()
                } label: {
                    Label("Откатить изменения", systemImage: "arrow.uturn.backward")
                }
                .disabled(!hasBackup)

                Button(role: .destructive) {
                    showingResetConfirmation = true
                } label: {
                    Label("Сбросить настройки WallMotion", systemImage: "trash")
                }
            } header: {
                Text("Действия")
            } footer: {
                Text(hasBackup ? "Резервная копия настроек приложения сохранена локально." : "Перед изменениями создайте резервную копию. Откат восстанавливает только настройки WallMotion.")
            }

            Section {
                NavigationLink {
                    SystemFeaturesView()
                } label: {
                    Label("Системные функции", systemImage: "switch.2")
                }
            } header: {
                Text("Модификации")
            } footer: {
                Text("Совместимость проверяется для iOS 26.3. Функции, требующие недоступного системного доступа, не запускаются.")
            }

            Section {
                Toggle("Автовоспроизведение видео", isOn: $autoplay)
                Toggle("Тактильный отклик", isOn: $haptics)
                Toggle("Подсказки в приложении", isOn: $showHints)
                Toggle("Тёмный стиль предпросмотра", isOn: $darkPreview)
            } header: {
                Text("Настройки WallMotion")
            } footer: {
                Text("Эти переключатели влияют только на интерфейс и поведение WallMotion.")
            }

            Section {
                unavailableRow("Dynamic Island", detail: "Недоступно без системных привилегий")
                unavailableRow("Модель и идентификатор устройства", detail: "iOS не разрешает сторонним приложениям менять MobileGestalt")
                unavailableRow("Подмена версии iOS", detail: "Не поддерживается публичным API")
                unavailableRow("Apple Intelligence и Siri AI", detail: "Нельзя включать или подменять системные функции из приложения")
                unavailableRow("Экспериментальные режимы iPadOS", detail: "Нет публичного API для изменения системного режима")
            } header: {
                Text("Системные функции")
            } footer: {
                Text("На iOS 26.3 без jailbreak приложение не может безопасно менять MobileGestalt или системные параметры. Эти пункты намеренно заблокированы: они не будут имитировать успешное применение.")
            }

            Section("Безопасность") {
                Label("Нет записи в системные разделы", systemImage: "lock.shield")
                Label("Нет приватных API и jailbreak-эксплойтов", systemImage: "checkmark.shield")
                Label("Откат затрагивает только данные WallMotion", systemImage: "arrow.uturn.backward.circle")
            }

            Section("О приложении") {
                LabeledContent("Название", value: "WallMotion")
                LabeledContent("Версия", value: "0.2.0")
                LabeledContent("iOS", value: "26.3+")
            }
        }
        .navigationTitle("Центр управления")
        .alert("WallMotion", isPresented: Binding(
            get: { notice != nil },
            set: { if !$0 { notice = nil } }
        )) {
            Button("OK", role: .cancel) { notice = nil }
        } message: {
            Text(notice ?? "")
        }
        .confirmationDialog("Сбросить настройки WallMotion?", isPresented: $showingResetConfirmation, titleVisibility: .visible) {
            Button("Сбросить настройки", role: .destructive) {
                saveBackup()
                autoplay = true
                haptics = true
                showHints = true
                darkPreview = true
                notice = "Настройки WallMotion сброшены. Резервная копия сохранена."
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Сбросятся только настройки приложения. Системные настройки iPhone не затрагиваются.")
        }
    }

    @ViewBuilder
    private func unavailableRow(_ title: String, detail: String) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "lock.fill")
                .foregroundStyle(.tertiary)
        }
        .accessibilityElement(children: .combine)
    }

    private func saveBackup() {
        let snapshot = Snapshot(
            autoplay: autoplay,
            haptics: haptics,
            showHints: showHints,
            darkPreview: darkPreview
        )
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        UserDefaults.standard.set(data, forKey: backupKey)
    }

    private func restoreBackup() {
        guard
            let data = UserDefaults.standard.data(forKey: backupKey),
            let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data)
        else {
            notice = "Резервная копия не найдена или повреждена."
            return
        }
        autoplay = snapshot.autoplay
        haptics = snapshot.haptics
        showHints = snapshot.showHints
        darkPreview = snapshot.darkPreview
        notice = "Настройки WallMotion восстановлены из резервной копии."
    }
}
