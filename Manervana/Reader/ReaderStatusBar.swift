import SwiftUI
import UIKit

struct ReaderStatusBar: View {
    @Environment(\.theme) private var theme
    let chapter: String
    let position: String
    let percent: Double
    let visible: Bool

    @State private var battery: Int?

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                if let battery {
                    Text("\(battery)")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .overlay(
                            RoundedRectangle(cornerRadius: 3)
                                .strokeBorder(theme.textSecondary, lineWidth: 1)
                        )
                }
                Text(Date.now, style: .time)
                Spacer(minLength: 8)
                Text(chapter + position)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 8)
                Text(percent * 100, format: .number.precision(.fractionLength(1)))
                + Text("%")
            }
            .font(.system(size: 11, weight: .medium))
            .monospacedDigit()
            .foregroundStyle(theme.textSecondary)
            .padding(.horizontal, 14)
            .frame(height: 24)
            .frame(maxWidth: .infinity)
            .background { GlassBar(tint: theme.panelSurface, tintOpacity: 0.9, edge: .bottom) }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(chapter)\(position). \(Int((percent * 100).rounded())) percent read.")
        }
        .opacity(visible ? 1 : 0)
        .allowsHitTesting(false)
        .accessibilityHidden(!visible)
        .onAppear(perform: refreshBattery)
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)) { _ in
            refreshBattery()
        }
    }

    private func refreshBattery() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        battery = level >= 0 ? Int((level * 100).rounded()) : nil
    }
}
