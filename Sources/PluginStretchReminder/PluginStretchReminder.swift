import KernelCore
import OSLog
import ProviderDocsView
import ProviderMenuBar
import ProviderMobileTabBar
import ProviderStorage
import ProviderSettingView
import SwiftUI

/// Stretch Reminder Plugin: reminds users to move their body.
///
/// 共享远程包：宿主（Lumi / Wakey / …）在装配时注入自己的品牌配置，
/// 插件本身不写死任何宿主品牌信息。
@MainActor
public final class PluginStretchReminder: SuperPlugin {
    /// 品牌配置（插件 id、日志子系统、无障碍标识前缀）。
    public let configuration: StretchReminderConfiguration

    /// 日志子系统跟随宿主注入的子系统，便于宿主在系统日志中区分品牌。
    nonisolated let logger: Logger

    public let id: String
    public let order: Int
    public let metadata: PluginMetadata

    /// - Parameters:
    ///   - configuration: 品牌配置。宿主必须传入自己的历史 id，
    ///     否则会丢失用户已保存的启用状态与插件专属数据目录。
    ///   - order: 插件启动顺序（数值越小越先启动）。
    ///   - policy: 启用策略。
    public init(
        configuration: StretchReminderConfiguration = StretchReminderConfiguration(),
        order: Int = 9,
        policy: PluginEnablePolicy = .enabledByDefault
    ) {
        self.configuration = configuration
        self.id = configuration.pluginID
        self.order = order
        self.metadata = PluginMetadata(
            id: configuration.pluginID,
            name: String(localized: "Stretch", table: "StretchReminder", bundle: .module, comment: "Name of the stretch reminder plugin"),
            description: String(localized: "Remind you to move your body every hour", table: "StretchReminder", bundle: .module, comment: "Description of what the Stretch Reminder plugin does"),
            version: "1.0.0",
            category: .general,
            stage: .stable,
            policy: policy
        )
        self.logger = Logger(subsystem: configuration.loggerSubsystem, category: "StretchReminder")
    }

    public func onBoot(kernel: KernelCoreContainer) throws {
        // 说明书条目：设置页「通用 → 说明书」中展示
        kernel.resolveProvider((any DocsViewProviding).self)?
            .addManual(DocsEntry(id: id, name: metadata.name) {
                StretchManualView()
            })

        // 按 CofficLab 存储规范，插件状态落盘在宿主分配的插件专属目录
        // （Binary Plist），而不是 UserDefaults。
        if let storage = kernel.resolveProvider((any StorageProviding).self) {
            StretchReminderManager.shared.attachStateStore(directory: storage.pluginDataDirectory(for: id))
        }

        try contributeMenuBar(to: kernel)
        try contributeMobileTab(to: kernel)

        // 设置页标签
        kernel.resolveProvider((any SettingViewProviding).self)?
            .addEntries([
                SettingEntryItem(
                    id: id,
                    title: String(localized: "Stretch", table: "StretchReminder", bundle: .module, comment: "Name of the stretch reminder plugin"),
                    systemImage: "figure.stand",
                    detail: { StretchSettingsView(configuration: self.configuration) }
                )
            ])
    }

    public func onEnable(kernel: KernelCoreContainer) async throws {
        try contributeMenuBar(to: kernel)
        try contributeMobileTab(to: kernel)
    }

    public func onShutdown(kernel: KernelCoreContainer) throws {
        kernel.resolveProvider((any DocsViewProviding).self)?.removeEntries(id: id)
        kernel.resolveProvider((any SettingViewProviding).self)?.removeEntries(ids: [id])

        // 清理：卸载插件时停止提醒定时器
        StretchReminderManager.shared.stop()
    }

    private func contributeMenuBar(to kernel: KernelCoreContainer) throws {
        guard let menuBar = kernel.resolveProvider(MenuBarProviding.self) else { return }
        let ownerID = id
        try kernel.trackContribution {
            menuBar.removeItems(ownedBy: ownerID)
        }
        menuBar.addPopup(MenuBarContribution(
            id: "\(id).popup",
            title: metadata.name,
            order: order,
            ownerPluginID: id
        ) {
            StretchReminderPopupView(configuration: self.configuration)
        })
    }

    /// 往 iOS 底部标签页插入本插件的整页 UI；macOS 无此注册表，自动跳过。
    private func contributeMobileTab(to kernel: KernelCoreContainer) throws {
        guard let tabs = kernel.resolveProvider((any MobileTabBarProviding).self) else { return }
        let ownerID = id
        try kernel.trackContribution {
            tabs.removeItems(ownedBy: ownerID)
        }
        let prefix = configuration.accessibilityIdentifierPrefix
        tabs.addItems([
            MobileTabBarItem(
                id: configuration.mobileTabID,
                title: metadata.name,
                systemImage: "figure.stand",
                order: order,
                ownerPluginID: id
            ) {
                AnyView(StretchMobileView(accessibilityIdentifierPrefix: prefix))
            }
        ])
    }
}
