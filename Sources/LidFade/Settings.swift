import SwiftUI
import FadeCore
import ServiceManagement

private struct HingeDiagram: View {
    let angle: Int?

    var body: some View {
        Canvas { context, size in
            let origin = CGPoint(x: size.width * 0.41, y: size.height - 7)
            let radius = size.height - 16
            let degrees = Double(angle ?? 95)
            let end = CGPoint(x: origin.x + radius * cos(degrees * .pi / 180),
                              y: origin.y - radius * sin(degrees * .pi / 180))
            var arc = Path()
            arc.addArc(center: origin, radius: radius * 0.58, startAngle: .zero,
                       endAngle: .degrees(-degrees), clockwise: true)
            context.stroke(arc, with: .color(.white.opacity(0.55)),
                           style: .init(lineWidth: 1.5, lineCap: .round, dash: [1, 4]))
            var frame = Path()
            frame.move(to: end)
            frame.addLine(to: origin)
            frame.addLine(to: CGPoint(x: origin.x + radius * 1.12, y: origin.y))
            context.stroke(frame, with: .color(.white), style: .init(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
            context.fill(Path(ellipseIn: CGRect(x: origin.x-4, y: origin.y-4, width: 8, height: 8)),
                         with: .color(Color(red: 1, green: 0.86, blue: 0.53)))
        }
        .frame(width: 122, height: 74)
        .accessibilityHidden(true)
    }
}

struct Settings: View {
    @ObservedObject var model: Controller

    private func text(_ key: Phrase) -> String { model.language.text(key) }

    private var status: String {
        if !model.enabled { return text(.disabled) }
        if !model.available { return text(.unavailable) }
        if model.missingSensor { return text(.sensorMissing) }
        if let angle = model.angle { return model.language.angle(angle) }
        return text(.reading)
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("LidFade").font(.system(size: 28, weight: .semibold, design: .rounded))
                    Text(status).font(.system(size: 13, weight: .medium)).monospacedDigit()
                }
                Spacer()
                HingeDiagram(angle: model.angle)
                    .opacity(model.angle == nil ? 0.42 : 1)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 20).padding(.vertical, 11)
            .background(LinearGradient(colors: [Color(red: 0.14, green: 0.13, blue: 0.29),
                                                Color(red: 0.39, green: 0.30, blue: 0.65),
                                                Color(red: 0.88, green: 0.54, blue: 0.46)],
                                       startPoint: .leading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(spacing: 13) {
                Toggle(isOn: Binding(get: { model.enabled }, set: { if $0 != model.enabled { model.toggle() } })) {
                    Label(text(.smooth), systemImage: "sun.max").fontWeight(.medium)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Divider()
                VStack(spacing: 6) {
                    HStack {
                        Text(text(.start))
                        Spacer()
                        Text("\(Int(model.threshold))°").monospacedDigit().foregroundStyle(.secondary)
                    }
                    HStack(spacing: 10) {
                        Text("35°")
                        Slider(value: Binding(get: { model.threshold }, set: { model.threshold = $0.rounded() }),
                               in: 35...85)
                            .accessibilityLabel(text(.slider))
                            .accessibilityValue("\(Int(model.threshold))°")
                        Text("85°")
                    }.font(.caption).foregroundStyle(.secondary)
                }
            }.settingsGroup()

            VStack(spacing: 12) {
                Toggle(isOn: Binding(get: { model.login }, set: model.setLogin)) {
                    Label(text(.autoStart), systemImage: "power")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if let note = model.loginNote {
                    Button(text(note)) { SMAppService.openSystemSettingsLoginItems() }
                        .buttonStyle(.link).font(.caption).fixedSize(horizontal: false, vertical: true)
                }
                Divider()
                Toggle(isOn: $model.background) {
                    Label(text(.keepRunning), systemImage: "menubar.rectangle")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text(text(model.background ? .backgroundOn : .backgroundOff))
                    .foregroundStyle(.secondary).font(.caption).frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                Divider()
                HStack {
                    Label(text(.language), systemImage: "globe")
                    Spacer()
                    Picker(text(.language), selection: $model.language) {
                        ForEach(Language.allCases, id: \.self) { language in
                            Text(language.name).tag(language)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .frame(width: 174)
                }
            }.settingsGroup()

            HStack {
                Button { model.preview() } label: {
                    Label(text(model.previewing ? .previewing : .preview), systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.previewing || !model.available)
                Spacer()
                Button(text(.quit)) { NSApp.terminate(nil) }.keyboardShortcut("q")
            }
            Text(text(.hint))
                .multilineTextAlignment(.center).font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18).frame(width: 388)
        .toggleStyle(.switch).controlSize(.regular)
        .onAppear { model.refreshLogin() }
    }
}

private extension View {
    func settingsGroup() -> some View {
        self.padding(15)
            .background(.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(.primary.opacity(0.08), lineWidth: 1))
    }
}
