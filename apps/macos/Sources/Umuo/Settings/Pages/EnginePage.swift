import SwiftUI
import UmuoCore

/// 引擎：自带 Key 的供应商与当前模型。Key 的规则见 `EngineEditor`。
struct EnginePage: View {
    let model: SettingsModel
    @Bindable var engine: EngineEditor

    init(model: SettingsModel) {
        self.model = model
        engine = model.engine
    }

    private var t: Translate { model.t }
    private var s: SettingsValues { model.values }

    var body: some View {
        let provider = model.provider
        Group {
            PrefGroup(title: t("prefs.engine.default")) {
                PrefRow(title: t("prefs.engine.provider"),
                        description: model.isLegacyProvider ? provider?.label
                            : provider?.local == true ? t("prefs.engine.localHint") : nil) {
                    EngineProviderPicker(t: t, selected: model.providerId, providers: model.providers) {
                        engine.switchProvider($0)
                    }
                }

                if OllamaMode.includes(model.providerId) {
                    OllamaModePicker(t: t, selected: model.providerId) { engine.switchProvider($0) }
                }

                if provider?.id == "custom" {
                    CustomEndpointAuthPicker(t: t, anonymous: s.customEndpointIsAnonymous) { anonymous in
                        model.commit(["customAnonymousBaseUrl": anonymous ? .string("") : .null])
                    }
                }

                if let provider, s.requiresKey(for: provider) {
                    PrefRow(title: t("prefs.engine.apiKey"),
                            note: model.keyStatusError != nil ? nil
                                : engine.keyNotice ?? (model.keyConfigured == true ? t("prefs.engine.keyConfigured") : t("prefs.engine.keyMissing")),
                            error: engine.keyError ?? model.keyStatusError) {
                        SecureField(t("prefs.engine.apiKey"), text: $engine.apiKey,
                                    prompt: Text(model.keyConfigured == true ? t("prefs.engine.keyKeep") : t("prefs.engine.keyPaste")))
                            .textFieldStyle(.roundedBorder).labelsHidden().multilineTextAlignment(.leading).frame(width: 210)
                            .accessibilityLabel(t("prefs.engine.apiKey"))
                            .onSubmit { Task { await engine.saveKey() } }
                        PrefButton(title: t("prefs.engine.keySave"),
                                   disabled: !engine.canSaveKey || engine.savingKey || engine.authorizingKey || engine.clearingKey) {
                            Task { await engine.saveKey() }
                        }
                    } extra: {
                        HStack(spacing: 8) {
                            if model.keyStatusError != nil {
                                PrefButton(title: t("prefs.engine.keyAuthorize"),
                                           disabled: engine.savingKey || engine.authorizingKey || engine.clearingKey) {
                                    Task { await engine.authorizeKey() }
                                }
                            }
                            // 读不出来的旧条目也要能清掉；放在下方动作行，避免德语 / 法语下与输入框、保存按钮挤占左侧说明
                            if model.keyConfigured == true || model.keyStatusError != nil {
                                PrefButton(title: t("prefs.engine.keyClear"), danger: true,
                                           disabled: engine.savingKey || engine.authorizingKey || engine.clearingKey) {
                                    Task { await engine.clearKey() }
                                }
                            }
                            if !provider.keysUrl.isEmpty {
                                Button(t("prefs.engine.getKey", ["name": provider.label])) {
                                    model.backend.openURL(provider.keysUrl)
                                }
                                .buttonStyle(.link).font(.callout)
                            }
                        }
                    }
                }

                if let provider, provider.id == OllamaMode.local || model.isLegacyProvider {
                    let azure = provider.id == "azure"
                    let title = t(azure ? "prefs.engine.azureEndpoint" : "prefs.engine.customBaseUrl")
                    let hint = t(azure ? "prefs.engine.azureEndpointHint"
                        : provider.local ? "prefs.engine.localBaseUrlHint" : "prefs.engine.customBaseUrlHint")
                    let placeholder = azure ? "https://<name>.openai.azure.com"
                        : provider.id == OllamaMode.local ? "http://localhost:11434/v1" : ""
                    PrefRow(title: title, description: hint, error: model.rowErrors["endpoint"]) {
                        DraftField(value: s.object("providerBaseUrls").string(provider.id),
                                   placeholder: placeholder, width: 240, label: title) { url in
                            var urls = model.values.object("providerBaseUrls")
                            urls[provider.id] = .string(url)
                            return model.commitRow("endpoint", ["providerBaseUrls": .object(urls)])
                        }
                        .id(provider.id)
                    }
                }

                if provider?.id == "custom" {
                    let anonymous = s.customEndpointIsAnonymous
                    let urlKey = s.customEndpointUrlKey
                    let title = t("prefs.engine.customBaseUrl")
                    PrefRow(title: title,
                            description: t(anonymous ? "prefs.engine.anonymousBaseUrlHint" : "prefs.engine.customBaseUrlHint"),
                            error: model.rowErrors["endpoint"]) {
                        DraftField(value: s.string(urlKey),
                                   placeholder: anonymous ? "http://localhost:8080/v1" : "https://gateway.internal/v1",
                                   width: 240, label: title) {
                            model.commitRow("endpoint", [urlKey: .string($0)])
                        }
                        .id(urlKey)
                    }
                }

                PrefRow(title: t("prefs.engine.model"),
                        description: t(provider?.id == "azure" ? "prefs.engine.modelAzureHint" : "prefs.engine.modelHint"),
                        note: engine.modelNotice,
                        error: model.rowErrors["model"]) {
                    // 系统组合框：能手填，下拉里是拉到的模型列表，没拉过就是内置的推荐模型
                    DraftField(value: s.string("model"), placeholder: provider?.defaultModel ?? "", width: 200,
                               suggestions: engine.models.isEmpty ? (provider?.suggestedModels ?? []) : engine.models,
                               label: t("prefs.engine.model")) {
                        model.commitRow("model", ["model": .string($0)])
                    }
                    if engine.fetchingModels {
                        ProgressView().controlSize(.small)
                            .accessibilityLabel(t("prefs.engine.fetchingModels"))
                    }
                    PrefButton(title: t("prefs.engine.fetchModels"), disabled: engine.fetchingModels) {
                        Task { await engine.fetchModels() }
                    }
                }
            }
        }
    }
}

enum OllamaMode {
    static let local = "ollama"
    static let cloud = "ollama-cloud"

    static func includes(_ id: String) -> Bool { id == local || id == cloud }
}

struct EngineProviderPicker: View {
    let t: Translate
    let selected: String
    let providers: [ProviderDetail]
    let onChange: (String) -> Void

    var body: some View {
        PrefPicker(label: t("prefs.engine.provider"), value: OllamaMode.includes(selected) ? OllamaMode.local : selected,
                   options: providers.filter { $0.id != OllamaMode.cloud }.map { ($0.id, $0.label) }, onChange: onChange)
    }
}

struct OllamaModePicker: View {
    let t: Translate
    let selected: String
    let onChange: (String) -> Void

    var body: some View {
        let title = t("prefs.engine.ollamaMode")
        PrefRow(title: title) {
            PrefPicker(label: title, value: selected, options: [
                (OllamaMode.local, t("prefs.engine.ollamaLocal")),
                (OllamaMode.cloud, t("prefs.engine.ollamaCloud")),
            ], onChange: onChange)
        }
    }
}

struct CustomEndpointAuthPicker: View {
    let t: Translate
    let anonymous: Bool
    let onChange: (Bool) -> Void

    var body: some View {
        let title = t("prefs.engine.auth")
        PrefRow(title: title) {
            PrefPicker(label: title, value: anonymous, options: [
                (false, t("prefs.engine.apiKey")),
                (true, t("prefs.engine.authNone")),
            ], onChange: onChange)
        }
    }
}
