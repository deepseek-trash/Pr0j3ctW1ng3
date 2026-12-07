import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case dark = "Dark"
    case red = "Red"
    case green = "Green"
    var id: String { rawValue }
}

struct LogEntry: Identifiable {
    let id = UUID()
    let text: String
}

struct ContentView: View {
    @State private var theme: AppTheme = .dark
    @State private var jailbroken = false
    @State private var jailbreaking = false
    @State private var showSettings = false
    @State private var showRespringAlert = false
    @State private var showRespringOverlay = false
    @State private var showBootScreen = false
    @State private var respringLoading = false
    @State private var logs: [LogEntry] = []
    @State private var progress: Double = 0
    @State private var statusText: String = "Ready"
    @State private var statusTone: StatusTone = .normal

    // Title animation
    @State private var tapCount = 0
    @State private var tapWorkItem: DispatchWorkItem?
    @State private var titleWobble = false
    @State private var lensLocation: CGPoint? = nil
    @State private var lensVisible = false
    @State private var letterOffsets: [CGFloat] = [0, 0, 0, 0, 0]
    @State private var letterOpacities: [Double] = [1, 1, 1, 1, 1]
    @State private var letterBlurs: [CGFloat] = [0, 0, 0, 0, 0]
    @State private var titleAnimating = false

    // Settings toggles (visual)
    @State private var tweakInjection = true
    @State private var verboseLogs = true
    @State private var safeMode = false
    @State private var hideEnvironment = false

    @State private var toastMessage: String? = nil

    private let titleChars: [String] = ["W", "1", "n", "g", "3"]

    enum StatusTone {
        case normal, armed, done
    }

    var body: some View {
        ZStack {
            background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                    .padding(.top, 8)
                    .padding(.horizontal, 20)

                Spacer().frame(height: 18)

                titleSection
                    .padding(.horizontal, 20)

                subtitle
                    .padding(.top, 6)

                Spacer().frame(height: 18)

                actionsCard
                    .padding(.horizontal, 20)

                if jailbroken {
                    sileoCard
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }

                statusCard
                    .padding(.horizontal, 20)
                    .padding(.top, 14)

                Spacer(minLength: 16)

                bottomArea
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
            }

            if showRespringOverlay {
                respringOverlay
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .zIndex(50)
            }

            if showBootScreen {
                bootScreen
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .zIndex(60)
            }

            if let toast = toastMessage {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.95))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.14), lineWidth: 1))
                        .shadow(color: .black.opacity(0.35), radius: 16, y: 8)
                        .padding(.bottom, 40)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(70)
            }
        }
        .sheet(isPresented: $showSettings) {
            settingsSheet
        }
        .alert("Reset SpringBoard?", isPresented: $showRespringAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Respring") {
                runFakeRespring()
            }
        } message: {
            Text("This will respring your device to finish the jailbreak.")
        }
        .animation(.easeInOut(duration: 0.25), value: jailbroken)
        .animation(.easeInOut(duration: 0.25), value: toastMessage)
    }

    // MARK: - Theme

    private var bgTop: Color {
        switch theme {
        case .dark: return Color(red: 0.06, green: 0.08, blue: 0.11)
        case .red: return Color(red: 0.11, green: 0.05, blue: 0.06)
        case .green: return Color(red: 0.04, green: 0.10, blue: 0.08)
        }
    }

    private var bgBottom: Color {
        switch theme {
        case .dark: return Color(red: 0.02, green: 0.03, blue: 0.05)
        case .red: return Color(red: 0.05, green: 0.02, blue: 0.03)
        case .green: return Color(red: 0.02, green: 0.05, blue: 0.04)
        }
    }

    private var glowColor: Color {
        switch theme {
        case .dark: return Color.white.opacity(0.08)
        case .red: return Color.red.opacity(0.18)
        case .green: return Color.green.opacity(0.16)
        }
    }

    private var accent: Color {
        switch theme {
        case .dark: return Color(red: 0.86, green: 0.91, blue: 0.97)
        case .red: return Color(red: 1.0, green: 0.58, blue: 0.60)
        case .green: return Color(red: 0.62, green: 0.95, blue: 0.78)
        }
    }

    private var titleColor: Color {
        switch theme {
        case .dark: return Color(red: 0.96, green: 0.97, blue: 0.99)
        case .red: return Color(red: 1.0, green: 0.74, blue: 0.76)
        case .green: return Color(red: 0.78, green: 0.97, blue: 0.87)
        }
    }

    private var cardStroke: Color {
        switch theme {
        case .dark: return Color.white.opacity(0.14)
        case .red: return Color.red.opacity(0.22)
        case .green: return Color.green.opacity(0.20)
        }
    }

    private var background: some View {
        ZStack {
            LinearGradient(colors: [bgTop, bgBottom], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [glowColor, .clear], center: .top, startRadius: 10, endRadius: 420)
                .offset(y: -120)
            RadialGradient(colors: [glowColor.opacity(0.7), .clear], center: .bottomLeading, startRadius: 10, endRadius: 340)
            LinearGradient(colors: [Color.white.opacity(0.03), .clear, Color.white.opacity(0.015)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    // MARK: - Sections

    private var topBar: some View {
        HStack {
            Color.clear.frame(width: 42, height: 42)
            Spacer()
            Text("iOS 16.7.16")
                .font(.system(size: 11, weight: .bold))
                .tracking(2)
                .foregroundColor(.white.opacity(0.35))
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white.opacity(0.9))
                    .frame(width: 42, height: 42)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    )
            }
        }
    }

    private var titleSection: some View {
        ZStack {
            // tap area / lens
            if let loc = lensLocation, lensVisible {
                Circle()
                    .fill(
                        RadialGradient(colors: [Color.white.opacity(0.35), Color.white.opacity(0.08), .clear],
                                       center: .topLeading, startRadius: 2, endRadius: 45)
                    )
                    .frame(width: 90, height: 90)
                    .overlay(Circle().stroke(Color.white.opacity(0.20), lineWidth: 1))
                    .blur(radius: 0.2)
                    .position(loc)
                    .allowsHitTesting(false)
            }

            VStack(spacing: 6) {
                Text("Pr0j3ct")
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .tracking(6)
                    .foregroundColor(.white.opacity(0.52))
                    .textCase(.uppercase)

                HStack(spacing: 0) {
                    ForEach(Array(titleChars.enumerated()), id: \.offset) { index, ch in
                        Text(ch)
                            .font(.system(size: 76, weight: .heavy, design: .default))
                            .foregroundColor(titleColor)
                            .shadow(color: accent.opacity(0.28), radius: 14, y: 4)
                            .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
                            .offset(x: letterOffsets[index])
                            .opacity(letterOpacities[index])
                            .blur(radius: letterBlurs[index])
                    }
                }
                .scaleEffect(titleWobble ? 1.015 : 1.0)
                .rotationEffect(.degrees(titleWobble ? -0.6 : 0))
                .animation(.spring(response: 0.28, dampingFraction: 0.45), value: titleWobble)
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 16)
            .contentShape(Rectangle())
            .gesture(
                SpatialTapGesture()
                    .onEnded { value in
                        handleTitleTap(at: value.location)
                    }
            )
        }
        .frame(height: 170)
    }

    private var actionsCard: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                actionButton(title: "Respring", hint: "Restart SpringBoard", action: { handleAction("respring") })
                actionButton(title: "Userspace Reboot", hint: "Safe reboot", action: { handleAction("userspace") })
            }
            HStack(spacing: 12) {
                actionButton(title: "Rebuild Icon Cache", hint: "Refresh icons", action: { handleAction("uicache") })
                actionButton(title: "Tweaks", hint: "Injection status", action: { handleAction("tweaks") })
            }
        }
        .padding(16)
        .glassCard(stroke: cardStroke)
    }

    private func actionButton(title: String, hint: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white.opacity(jailbroken ? 0.95 : 0.35))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                Text(hint)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(jailbroken ? 0.5 : 0.2))
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 54)
            .padding(.vertical, 10)
            .padding(.horizontal, 8)
            .background(Color.white.opacity(jailbroken ? 0.05 : 0.03), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(jailbroken ? 0.10 : 0.06), lineWidth: 1)
            )
        }
        .disabled(!jailbroken)
        .buttonStyle(.plain)
    }

    private var sileoCard: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 0.35, green: 0.84, blue: 0.80), Color(red: 0.16, green: 0.66, blue: 0.63)],
                                         startPoint: .top, endPoint: .bottom))
                Image(systemName: "shippingbox.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundColor(.white.opacity(0.95))
            }
            .frame(width: 58, height: 58)
            .shadow(color: .black.opacity(0.25), radius: 10, y: 6)

            VStack(alignment: .leading, spacing: 3) {
                Text("Sileo")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white.opacity(0.95))
                Text("Package Manager")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.55))
            }
            Spacer()
            Text("Installed")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white.opacity(0.55))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.white.opacity(0.06), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.10), lineWidth: 1))
        }
        .padding(16)
        .glassCard(stroke: cardStroke)
        .onTapGesture {
            if jailbroken { showToast("Sileo is installed") }
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("STATUS")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(2)
                    .foregroundColor(.white.opacity(0.55))
                Spacer()
                Text(statusText)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(statusColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(statusBg, in: Capsule())
                    .overlay(Capsule().stroke(statusColor.opacity(0.2), lineWidth: 1))
            }

            Spacer(minLength: 8)

            ZStack(alignment: .bottomLeading) {
                if logs.isEmpty {
                    Text("Ready to jailbreak.")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.25))
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        let visible = Array(logs.suffix(6))
                        ForEach(Array(visible.enumerated()), id: \.element.id) { idx, entry in
                            let age = (visible.count - 1) - idx
                            Text(entry.text)
                                .font(.system(size: fontSizeForAge(age), weight: .semibold))
                                .foregroundColor(.white.opacity(opacityForAge(age)))
                                .blur(radius: blurForAge(age))
                                .offset(y: offsetForAge(age))
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .animation(.easeOut(duration: 0.35), value: logs.count)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(minHeight: 110, alignment: .bottomLeading)
            .clipped()

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.07))
                    Capsule()
                        .fill(LinearGradient(colors: [Color.white.opacity(0.15), accent, Color.white.opacity(0.15)],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(0, geo.size.width * progress))
                        .shadow(color: accent.opacity(0.25), radius: 8)
                        .animation(.easeOut(duration: 0.4), value: progress)
                }
            }
            .frame(height: 3)
        }
        .padding(18)
        .glassCard(stroke: cardStroke)
    }

    private var statusColor: Color {
        switch statusTone {
        case .normal: return .white.opacity(0.55)
        case .armed: return Color(red: 0.96, green: 0.86, blue: 0.58)
        case .done: return Color(red: 0.72, green: 0.92, blue: 0.80)
        }
    }

    private var statusBg: Color {
        switch statusTone {
        case .normal: return Color.white.opacity(0.06)
        case .armed: return Color(red: 0.96, green: 0.86, blue: 0.58).opacity(0.10)
        case .done: return Color(red: 0.62, green: 0.92, blue: 0.78).opacity(0.12)
        }
    }

    private func opacityForAge(_ age: Int) -> Double {
        switch age {
        case 0: return 1.0
        case 1: return 0.52
        case 2: return 0.30
        case 3: return 0.16
        default: return 0.08
        }
    }
    private func blurForAge(_ age: Int) -> CGFloat {
        switch age {
        case 0: return 0
        case 1: return 0.6
        case 2: return 1.4
        case 3: return 2.4
        default: return 3.2
        }
    }
    private func fontSizeForAge(_ age: Int) -> CGFloat {
        switch age {
        case 0: return 16
        case 1: return 13
        case 2: return 12
        case 3: return 11
        default: return 10
        }
    }
    private func offsetForAge(_ age: Int) -> CGFloat {
        switch age {
        case 0: return 0
        case 1: return -1
        case 2: return -2
        case 3: return -3
        default: return -4
        }
    }

    private var bottomArea: some View {
        VStack(spacing: 12) {
            Button {
                runJailbreak()
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: jailbroken
                                    ? [Color.white.opacity(0.08), Color.white.opacity(0.04)]
                                    : [Color.white.opacity(0.16), Color.white.opacity(0.07)],
                                startPoint: .top, endPoint: .bottom
                            )
                        )
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.white.opacity(jailbroken ? 0.10 : 0.24), lineWidth: 1)
                    Text(jailbroken ? "Jailbroken" : (jailbreaking ? "Jailbreaking..." : "Jailbreak"))
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundColor(.white.opacity(jailbroken ? 0.38 : 0.96))
                }
                .frame(height: 62)
                .shadow(color: .black.opacity(jailbroken ? 0.10 : 0.28), radius: 16, y: 10)
            }
            .disabled(jailbroken || jailbreaking)
            .buttonStyle(.plain)

            Text(jailbroken ? "Pr0j3ct W1ng3 • jailbroken" : "Pr0j3ct W1ng3 • visual build")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.24))
        }
    }

    // MARK: - Settings

    private var settingsSheet: some View {
        ZStack {
            LinearGradient(colors: [bgTop.opacity(0.98), bgBottom.opacity(0.98)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Capsule()
                        .fill(Color.white.opacity(0.22))
                        .frame(width: 42, height: 5)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)

                    Text("Settings")
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundColor(.white.opacity(0.95))
                        .padding(.top, 6)

                    sectionLabel("Theme")
                    settingsRow(title: "Appearance", subtitle: "Choose your style") {
                        HStack(spacing: 6) {
                            ForEach(AppTheme.allCases) { t in
                                Button {
                                    theme = t
                                } label: {
                                    Text(t.rawValue)
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(theme == t ? .white : .white.opacity(0.55))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 9)
                                        .background(theme == t ? Color.white.opacity(0.14) : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(4)
                        .background(Color.black.opacity(0.20), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 1))
                    }

                    if jailbroken {
                        sectionLabel("Jailbreak")
                        settingsToggleRow(title: "Tweak Injection", subtitle: "Enable tweak loading", isOn: $tweakInjection)
                        settingsToggleRow(title: "Verbose Logs", subtitle: "Show detailed steps", isOn: $verboseLogs)
                        settingsToggleRow(title: "Safe Mode", subtitle: "Disable tweaks on next boot", isOn: $safeMode)
                        settingsToggleRow(title: "Hide Environment", subtitle: "Reduce jailbreak detection", isOn: $hideEnvironment)

                        sectionLabel("About")
                        settingsRow(title: "Pr0j3ct W1ng3", subtitle: "Version 1.0 (visual)") {
                            Text("iPhone X")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.white.opacity(0.55))
                        }

                        Button {
                            // does nothing
                        } label: {
                            Text("Hide Jailbreak")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white.opacity(0.65))
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)

                        Text("Visual demo UI. Actions are simulated for presentation.")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.28))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 8)
                    } else {
                        Text("More settings will be available after jailbreak.")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white.opacity(0.28))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 18)
                    }

                    Spacer(minLength: 30)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.hidden)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .bold))
            .tracking(2)
            .foregroundColor(.white.opacity(0.5))
            .padding(.top, 8)
            .padding(.leading, 4)
    }

    private func settingsRow<Content: View>(title: String, subtitle: String, @ViewBuilder trailing: () -> Content) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white.opacity(0.94))
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.48))
            }
            Spacer()
            trailing()
        }
        .padding(14)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.07), lineWidth: 1))
    }

    private func settingsToggleRow(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        settingsRow(title: title, subtitle: subtitle) {
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(accent.opacity(0.8))
        }
    }

    // MARK: - Overlays

    private var respringOverlay: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if respringLoading {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(.white.opacity(0.85))
                    .scaleEffect(1.2)
            }
        }
    }

    private var bootScreen: some View {
        ZStack {
            background.ignoresSafeArea()
            VStack(spacing: 18) {
                Spacer()
                Text("Pr0j3ct W1ng3")
                    .font(.system(size: 68, weight: .heavy))
                    .foregroundColor(titleColor)
                    .shadow(color: accent.opacity(0.28), radius: 18, y: 6)
                Text("jailbroken")
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(5)
                    .textCase(.uppercase)
                    .foregroundColor(.white.opacity(0.55))
                Spacer()
            }
        }
    }

    // MARK: - Logic

    private func handleTitleTap(at location: CGPoint) {
        if titleAnimating { return }
        tapCount += 1
        tapWorkItem?.cancel()

        if tapCount >= 3 {
            tapCount = 0
            triggerTripleTapAnimation()
            return
        }

        let work = DispatchWorkItem {
            let count = tapCount
            tapCount = 0
            if count > 0 {
                triggerSingleTapDistortion(at: location)
            }
        }
        tapWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36, execute: work)
    }

    private func triggerSingleTapDistortion(at location: CGPoint) {
        lensLocation = location
        lensVisible = true
        titleWobble = true

        // quick local letter distortion
        let baseX: CGFloat = 140 // approximate center
        for i in 0..<letterOffsets.count {
            let charCenter = CGFloat(i) * 38 + 30
            let dx = charCenter - (location.x - baseX)
            let dist = max(18, abs(dx))
            let force = max(0, 1 - dist / 120)
            if force > 0 {
                letterOffsets[i] = (dx >= 0 ? 1 : -1) * force * 2.5
                letterBlurs[i] = force * 0.5
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            titleWobble = false
            for i in 0..<letterOffsets.count {
                letterOffsets[i] = 0
                letterBlurs[i] = 0
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            lensVisible = false
        }
    }

    private func triggerTripleTapAnimation() {
        guard !titleAnimating else { return }
        titleAnimating = true
        let order = [4, 3, 2, 1, 0] // 3 -> w
        let distance: CGFloat = 180

        // phase 1: go right one by one
        for (step, idx) in order.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(step) * 0.09) {
                withAnimation(.easeIn(duration: 0.35)) {
                    letterOffsets[idx] = distance
                    letterOpacities[idx] = 0
                    letterBlurs[idx] = 1.2
                }
            }
        }

        let phase1End = Double(order.count) * 0.09 + 0.42

        // snap to left
        DispatchQueue.main.asyncAfter(deadline: .now() + phase1End) {
            for idx in order {
                letterOffsets[idx] = -distance
                letterOpacities[idx] = 0
                letterBlurs[idx] = 1.2
            }
        }

        // phase 2: return from left one by one
        let phase2Start = phase1End + 0.06
        for (step, idx) in order.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + phase2Start + Double(step) * 0.09) {
                withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                    letterOffsets[idx] = 0
                    letterOpacities[idx] = 1
                    letterBlurs[idx] = 0
                }
            }
        }

        let end = phase2Start + Double(order.count) * 0.09 + 0.45
        DispatchQueue.main.asyncAfter(deadline: .now() + end) {
            for i in 0..<letterOffsets.count {
                letterOffsets[i] = 0
                letterOpacities[i] = 1
                letterBlurs[i] = 0
            }
            titleAnimating = false
        }
    }

    private func runJailbreak() {
        guard !jailbreaking && !jailbroken else { return }
        jailbreaking = true
        statusText = "Running"
        statusTone = .armed
        logs = []
        progress = 0

        let steps = [
            "Ensuring resources...",
            "Checking environment...",
            "Finding kernel base...",
            "Exploiting kernel...",
            "Bypassing PAC...",
            "Bypassing PPL...",
            "Getting kernel r/w...",
            "Patching kernel...",
            "Installing bootstrap...",
            "Loading tweak injection...",
            "Finalizing jailbreak..."
        ]

        Task { @MainActor in
            appendLog("Starting Pr0j3ct W1ng3...")
            for (i, step) in steps.enumerated() {
                let delay = UInt64((0.65 + Double.random(in: 0...0.55)) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: delay)
                appendLog(step)
                progress = Double(i + 1) / Double(steps.count)
            }
            try? await Task.sleep(nanoseconds: 700_000_000)
            appendLog("Done.")
            progress = 1.0
            statusText = "Jailbroken"
            statusTone = .done
            jailbreaking = false
            jailbroken = true

            try? await Task.sleep(nanoseconds: 450_000_000)
            showRespringAlert = true
        }
    }

    private func appendLog(_ text: String) {
        logs.append(LogEntry(text: text))
    }

    private func handleAction(_ name: String) {
        guard jailbroken, !jailbreaking else { return }
        switch name {
        case "respring":
            showRespringAlert = true
        case "userspace":
            Task { @MainActor in
                statusText = "Rebooting"
                statusTone = .armed
                appendLog("Userspace reboot...")
                try? await Task.sleep(nanoseconds: 700_000_000)
                appendLog("Stopping services...")
                try? await Task.sleep(nanoseconds: 700_000_000)
                showRespringOverlay = true
                respringLoading = false
                try? await Task.sleep(nanoseconds: 900_000_000)
                respringLoading = true
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                respringLoading = false
                showRespringOverlay = false
                appendLog("Userspace reboot complete.")
                statusText = "Jailbroken"
                statusTone = .done
                showToast("Userspace reboot complete")
            }
        case "uicache":
            Task { @MainActor in
                statusText = "Running"
                statusTone = .armed
                appendLog("Rebuilding icon cache...")
                try? await Task.sleep(nanoseconds: 900_000_000)
                appendLog("Refreshing SpringBoard icons...")
                try? await Task.sleep(nanoseconds: 900_000_000)
                appendLog("Icon cache rebuilt.")
                statusText = "Jailbroken"
                statusTone = .done
                showToast("Icon cache rebuilt")
            }
        case "tweaks":
            appendLog("Tweak injection: enabled")
            showToast("Tweak injection is enabled")
        default:
            break
        }
    }

    private func runFakeRespring() {
        guard !showRespringOverlay else { return }
        showSettings = false
        Task { @MainActor in
            showRespringOverlay = true
            respringLoading = false
            try? await Task.sleep(nanoseconds: 500_000_000)
            respringLoading = true
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            respringLoading = false
            try? await Task.sleep(nanoseconds: 500_000_000)

            showBootScreen = true
            try? await Task.sleep(nanoseconds: 250_000_000)
            showRespringOverlay = false

            try? await Task.sleep(nanoseconds: 2_200_000_000)
            withAnimation(.easeOut(duration: 0.5)) {
                showBootScreen = false
            }

            if !jailbroken {
                jailbroken = true
                statusText = "Jailbroken"
                statusTone = .done
                progress = 1.0
                if logs.isEmpty { appendLog("Done.") }
            }
        }
    }

    private func showToast(_ message: String) {
        toastMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            if toastMessage == message {
                toastMessage = nil
            }
        }
    }
}

extension View {
    func glassCard(stroke: Color) -> some View {
        self
            .background(
                .ultraThinMaterial,
                in: RoundedRectangle(cornerRadius: 28, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(stroke, lineWidth: 1)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(
                        LinearGradient(colors: [Color.white.opacity(0.28), .clear, Color.white.opacity(0.06)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1
                    )
                    .padding(0.5)
            )
            .shadow(color: .black.opacity(0.28), radius: 20, y: 10)
    }
}
