import SwiftUI

public struct StretchReminderPopupView: View {
    @State private var manager = StretchReminderManager.shared

    let configuration: StretchReminderConfiguration

    public init(configuration: StretchReminderConfiguration) {
        self.configuration = configuration
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Header、间隔选择器与开始按钮同一行：左侧插件名，右侧常用 chip、
            // overflow 下拉与开始按钮；不再单列「间隔」小标题。
            HStack(spacing: 4) {
                Image(systemName: "figure.stand")
                    .font(.system(size: 11))
                    .foregroundColor(.orange)
                Text("Stretch", tableName: "StretchReminder", bundle: .module)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.primary)

                Spacer()

                StretchIntervalPicker(configuration: configuration)

                StretchReminderControls()
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 4)

            VStack(alignment: .leading, spacing: 4) {
                Text("Status", tableName: "StretchReminder", bundle: .module)
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.top, 4)
                StretchReminderStatusInfo()
            }
        }
        .padding(.bottom, 8)
        .background(
            ZStack {
                LinearGradient(colors: [Color.orange.opacity(0.05), Color.red.opacity(0.03), Color.clear], startPoint: .topLeading, endPoint: .bottomTrailing)
                ZStack {
                    Image(systemName: "figure.stand")
                        .font(.system(size: 80))
                        .foregroundColor(.orange.opacity(0.04))
                        .rotationEffect(.degrees(-15))
                        .offset(x: 100, y: 40)
                }
            }
        )
        .clipped()
    }
}
