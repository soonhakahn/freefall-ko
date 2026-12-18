import FreefallClient
import FreefallCore
import SwiftUI

/// Step 3, Voice: the talk shortcut, then speech to text. The on-device
/// models are the installer from Settings > Voice (`SpeechModels`): size,
/// installed state, the recommended default, download progress and Cancel.
/// Nothing downloads until the user picks a model, and nothing is bundled in
/// the DMG; every file is checked against its SHA-256 by the brain before it
/// counts. Continuing with no model is fine: speech then goes to the cloud,
/// or the user types instead.
extension OnboardingView {
    @ViewBuilder var voiceStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Text(state.t("Hold")).font(.system(.title3, weight: .semibold)).foregroundStyle(OB.ink)
                if state.companion.talk == .defaultTalk {
                    OBKeycap(text: "⌃ control")
                    Text("+").font(.title3).foregroundStyle(OB.ink2)
                    OBKeycap(text: "space")
                } else {
                    OBKeycap(text: state.companion.talk.display)
                }
                Text(state.t("to talk, in any app.")).font(.system(.title3, weight: .semibold)).foregroundStyle(OB.ink)
            }
            .accessibilityElement(children: .ignore)
            .obLabel(state.t("Hold {1} to talk, in any app. Change it in Settings > Shortcuts.", [state.companion.talk.words]))

            speechModelList

            OBSwitch(title: state.t("Also speak replies"), detail: state.t("Off by default. Answers are always written on screen; this reads them out loud too."),
                     isOn: $state.voiceOn, hint: state.t("Turns spoken replies on or off. Answers stay written on screen either way."))
            if state.voiceOn {
                HStack(spacing: 12) {
                    OBSegments(label: state.t("Reply voice"), options: [(SpeechSettings.Engine.system, state.t("On this Mac")), (.openai, state.t("OpenAI"))],
                               selection: Binding(get: { state.voiceEngine }, set: { e in
                                   state.voiceEngine = e
                                   state.voiceName = ""
                               }))
                    Button { state.playTestReply() } label: {
                        Label(state.t("Play a test reply"), systemImage: "speaker.wave.2.fill").labelStyle(.titleAndIcon)
                    }
                    .buttonStyle(OBSecondaryButton())
                    .obControl(state.t("Play a test reply"), hint: state.t("Speaks one sample line in the chosen voice. No microphone needed."))
                }
                Text(voiceNote).font(.callout).foregroundStyle(OB.ink2).fixedSize(horizontal: false, vertical: true)
            }
        }
        .onAppear { if !isStatic { speech.refresh() } }
    }

    var voiceNote: String {
        if state.voiceEngine == .system { return state.t("Spoken on this Mac. Nothing leaves it.") }
        return state.keyIsSaved("OPENAI_API_KEY")
            ? state.t("Each reply's text goes to OpenAI.") : state.t("Needs an OpenAI key. Until then it speaks on this Mac.")
    }

    // MARK: Speech to text

    @ViewBuilder var speechModelList: some View {
        VStack(alignment: .leading, spacing: 6) {
            let heading = state.t("Speech to text")
            Text(heading).font(.system(.headline)).foregroundStyle(OB.ink)
                .obLabel(heading).accessibilityAddTraits(.isHeader)
            if !speech.available {
                Text(state.t("On-device speech needs Python 3.12 or 3.13 in this brain. You can still use the cloud, or set it up later in Settings > Voice."))
                    .font(.callout).foregroundStyle(OB.ink2).fixedSize(horizontal: false, vertical: true)
            } else if speech.needsRuntime {
                Text(state.t("On-device speech is not part of this brain. Freefall.dmg includes it. You can still use the cloud."))
                    .font(.callout).foregroundStyle(OB.ink2).fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: 0) {
                ForEach(Array(LocalSpeechModel.all.enumerated()), id: \.element.id) { i, m in
                    if i > 0 { Rectangle().fill(OB.line).frame(height: 1).padding(.leading, 14) }
                    speechRow(m)
                }
                Rectangle().fill(OB.line).frame(height: 1).padding(.leading, 14)
                cloudRow
            }
            .background(RoundedRectangle(cornerRadius: 14).fill(OB.card))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(OB.line, lineWidth: 1))
            Text(speechNote).font(.callout).foregroundStyle(OB.ink2).fixedSize(horizontal: false, vertical: true)
        }
    }

    var speechNote: String {
        state.speechModel.isEmpty
            ? state.t("Nothing downloads until you pick a model. You can continue without one and pick it later in Settings > Voice.")
            : state.t("Your voice stays on this Mac, so Live mode stays off. The text of what you say still goes to your model.")
    }

    func speechRow(_ m: LocalSpeechModel) -> some View {
        let s = speech.state(m.id)
        let inUse = state.speechModel == m.id && s == .ready
        return HStack(spacing: 12) {
            Image(systemName: inUse ? "checkmark.circle.fill" : "waveform")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(inUse ? OB.accentText : OB.ink2)
                .frame(width: 22).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(m.name).font(.system(.body, weight: .semibold)).foregroundStyle(OB.ink)
                    Text(m.isDefault ? state.t("Recommended · {1}", [m.size]) : m.size).font(.callout).foregroundStyle(OB.ink2)
                }
                if case .downloading(let p) = s {
                    HStack(spacing: 8) {
                        OBProgressBar(value: p).frame(width: 180)
                        Text(state.t("Downloading {1}%", ["\(Int(p * 100))"])).font(.callout.monospacedDigit()).foregroundStyle(OB.ink2)
                    }
                } else if case .failed(let why) = s {
                    Text(state.dt(why)).font(.callout).foregroundStyle(OB.ink).fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(state.dt(m.note)).font(.callout).foregroundStyle(OB.ink2).lineLimit(1)
                }
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 8)
            speechAction(m, s, inUse: inUse)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder func speechAction(_ m: LocalSpeechModel, _ s: SpeechModelState, inUse: Bool) -> some View {
        switch s {
        case .checking, .unavailable:
            if speech.available && !speech.needsRuntime && !isStatic { ProgressView().controlSize(.small) }
        case .missing, .failed:
            Button(s == .missing ? state.t("Download") : state.t("Try again")) { download(m) }
                .buttonStyle(OBSecondaryButton())
                .disabled(speech.working != nil || speech.needsRuntime || !speech.available)
                .obControl(state.t("Download {1}", [m.name]), hint: state.t("Downloads {1} once from Hugging Face, checks every file, then keeps your voice on this Mac", [m.size]))
        case .downloading:
            Button(state.t("Cancel")) { speech.cancel() }
                .buttonStyle(OBSecondaryButton())
                .obControl(state.t("Cancel download"), hint: state.t("Stops the {1} download. Nothing half-downloaded is kept.", [m.name]))
        case .ready:
            if inUse {
                OBStatusTag(on: true, onText: state.t("In use")).obLabel(state.t("{1}: in use", [m.name]))
            } else {
                Button(state.t("Use")) { state.speechModel = m.id }
                    .buttonStyle(OBSecondaryButton())
                    .obControl(state.t("Use {1}", [m.name]), hint: state.t("Already on this Mac. Turns your speech into text here."))
            }
        }
    }

    func download(_ m: LocalSpeechModel) {
        speech.install(m.id) { [state] in state.speechModel = m.id }
    }

    var cloudRow: some View {
        let on = state.speechModel.isEmpty
        return HStack(spacing: 12) {
            Image(systemName: on ? "checkmark.circle.fill" : "cloud")
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(on ? OB.accentText : OB.ink2)
                .frame(width: 22).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(state.t("Cloud")).font(.system(.body, weight: .semibold)).foregroundStyle(OB.ink)
                Text(state.t("No download. Your voice goes with your request, to the companies you agreed to."))
                    .font(.callout).foregroundStyle(OB.ink2).fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 8)
            if on {
                OBStatusTag(on: true, onText: state.t("In use")).obLabel(state.t("Cloud speech to text: in use"))
            } else {
                Button(state.t("Use")) { state.speechModel = "" }
                    .buttonStyle(OBSecondaryButton())
                    .obControl(state.t("Use cloud speech to text"), hint: state.t("Sends your voice with your request instead of keeping it on this Mac"))
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
    }
}

/// A thin progress bar drawn in SwiftUI (so it also renders to PNG).
struct OBProgressBar: View {
    let value: Double
    @Environment(\.uiLanguage) private var lang
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(OB.line)
                Capsule().fill(OB.action).frame(width: g.size.width * min(1, max(0, value)))
            }
        }
        .frame(height: 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L10n.t("Download progress", lang))
        .accessibilityValue(L10n.t("{1} percent", lang, ["\(Int(value * 100))"]))
    }
}
