import SwiftUI

private struct SystemFeature: Identifiable {
    enum Availability {
        case settings
        case deviceDependent
        case unavailable
    }

    let id: String
    let title: String
    let subtitle: String
    let availability: Availability
    let instructions: String
}

struct SystemFeaturesView: View {
    private let features: [SystemFeature] = [
        .init(id: "aod", title: "Always-On Display", subtitle: "Постоянно включённый экран блокировки", availability: .deviceDependent, instructions: "Доступно только на совместимых моделях iPhone. Проверьте: Настройки → Экран и яркость → Всегда включённый дисплей. WallMotion не может включить эту аппаратную функцию на неподдерживаемом устройстве."),
        .init(id: "aod-brightness", title: "Яркость AOD", subtitle: "Настройка отображения Always-On", availability: .unavailable, instructions: "Публичного API для изменения внутренней яркости AOD нет. На iOS 26.3 системная модификация через MobileGestalt недоступна используемым Nugget способом."),
        .init(id: "boot-sound", title: "Звук загрузки", subtitle: "Звук при включении iPhone", availability: .unavailable, instructions: "Включение системного звука загрузки требует изменения защищённых системных параметров. WallMotion не будет записывать их обходными методами."),
        .init(id: "charge-limit", title: "Лимит заряда 80%", subtitle: "Ограничение максимального заряда", availability: .deviceDependent, instructions: "На поддерживаемых моделях откройте Настройки → Аккумулятор → Зарядка и выберите ограничение 80%. На более старых моделях этот пункт может отсутствовать. Приложение не может менять системный лимит через публичный API."),
        .init(id: "tap-wake", title: "Tap to Wake", subtitle: "Пробуждение касанием экрана", availability: .settings, instructions: "Откройте Настройки → Универсальный доступ → Касание → Касание для пробуждения. Если переключатель отсутствует, модель устройства может не поддерживать эту функцию."),
        .init(id: "stage-manager", title: "Stage Manager", subtitle: "Многозадачность окон на iPad", availability: .deviceDependent, instructions: "Функция предназначена для совместимых моделей iPad. Проверьте Настройки → Многозадачность и жесты. На iPhone Stage Manager не поддерживается."),
        .init(id: "apple-pencil", title: "Apple Pencil", subtitle: "Настройки совместимости Apple Pencil", availability: .deviceDependent, instructions: "Это настройки iPad и совместимого Apple Pencil. Подключите Pencil к поддерживаемому iPad и откройте Настройки → Apple Pencil. На iPhone эта функция неприменима."),
        .init(id: "action-button", title: "Кнопка действия", subtitle: "Настройка Action Button", availability: .deviceDependent, instructions: "Доступно только на моделях iPhone с физической кнопкой действия. На поддерживаемом устройстве откройте Настройки → Кнопка действия. На моделях без этой кнопки программно добавить её нельзя."),
        .init(id: "crash-sos", title: "SOS при столкновении", subtitle: "Обнаружение серьёзной автомобильной аварии", availability: .deviceDependent, instructions: "Обнаружение аварий зависит от модели устройства и региона. Проверьте Настройки → Экстренный вызов — SOS. WallMotion не может добавить датчики или включить функцию на неподдерживаемом устройстве."),
        .init(id: "parallax", title: "Отключить параллакс", subtitle: "Уменьшение движения интерфейса", availability: .settings, instructions: "Откройте Настройки → Универсальный доступ → Движение → Уменьшение движения. Это штатная настройка iOS, которая уменьшает движение интерфейса и эффект параллакса.")
    ]

    var body: some View {
        List {
            Section {
                ForEach(features) { feature in
                    NavigationLink {
                        SystemFeatureDetailView(feature: feature)
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(feature.title)
                                Text(feature.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            statusLabel(for: feature.availability)
                        }
                    }
                }
            } header: {
                Text("Функции iOS")
            } footer: {
                Text("Версия устройства: iOS 26.3. Статус показывает, доступна ли штатная настройка или требуется системная модификация. Наличие пункта в списке не означает, что устройство поддерживает функцию.")
            }

            Section("Почему нет кнопки «Применить»?") {
                Text("Обычное приложение не имеет доступа к MobileGestalt и защищённым настройкам iOS. Официальный Nugget указывает, что MobileGestalt и AI Enabler не поддерживаются на iOS 26.2 и новее. Поэтому на iOS 26.3 здесь доступны безопасные инструкции, а не фиктивные переключатели.")
            }
        }
        .navigationTitle("Системные функции")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func statusLabel(for availability: SystemFeature.Availability) -> some View {
        switch availability {
        case .settings:
            Label("В настройках", systemImage: "gear")
                .font(.caption2)
                .foregroundStyle(.green)
        case .deviceDependent:
            Label("Зависит от модели", systemImage: "iphone")
                .font(.caption2)
                .foregroundStyle(.secondary)
        case .unavailable:
            Label("Недоступно", systemImage: "lock.fill")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

private struct SystemFeatureDetailView: View {
    let feature: SystemFeature

    var body: some View {
        Form {
            Section {
                Text(feature.subtitle)
                    .foregroundStyle(.secondary)
                Text(feature.instructions)
            } header: {
                Text(feature.title)
            }

            Section("Безопасность") {
                Label("WallMotion не меняет системные файлы", systemImage: "lock.shield")
                Label("Нет приватных API или эксплойтов", systemImage: "checkmark.shield")
            }
        }
        .navigationTitle(feature.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
