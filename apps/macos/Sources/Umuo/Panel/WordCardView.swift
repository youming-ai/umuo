import SwiftUI

/// 单词词卡（PRD §5.2）。
///
/// 与「一行译文」的区别在于它要能被人**读进去**：音标在上、释义按常用度排。
/// 词形变化与例句这类学习内容已退出（第四批精简）。
struct WordCardView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    let card: WordCard
    let t: Translate
    let speak: () -> Void

    private var secondaryText: Color { CoffeeColor.secondaryText(in: scheme, contrast: contrast) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(card.word).font(.title2.weight(.semibold))
                    .foregroundStyle(Color.primary)
                if let phonetic = card.phonetic, !phonetic.isEmpty {
                    Text(phonetic).font(.callout).foregroundStyle(secondaryText)
                }
                Spacer(minLength: 0)
                PanelButton(t("wordCard.speak"), systemImage: "speaker.wave.2", action: speak)
            }

            if !card.senses.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    // 行的标识由内容派生，不用下标：内容变化时下标会把状态错配到别的行上
                    ForEach(card.senses, id: \.self) { sense in
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            if !sense.partOfSpeech.isEmpty {
                                Text(sense.partOfSpeech).foregroundStyle(secondaryText).fixedSize()
                            }
                            Text(sense.definition).foregroundStyle(Color.primary)
                                .lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .font(.body)
                    }
                }
            }
        }
        .textSelection(.enabled)
    }
}
