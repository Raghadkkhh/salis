//
//  DiwaniyaTopicView.swift
//  salis
//
//  DiwaniyaTopic (11-B): the part that shows when "دور سالفة" is on.
//  Categories, the topic card, and "غيّر السالفة". Everyone sees the same topic.
//

import SwiftUI

struct DiwaniyaTopicView: View {
    @Binding var category: DiwaniyaCategory
    @Binding var topicIndex: Int
    /// Who picked this topic, when it was someone else ("اختارتها ريم"). nil when it's mine.
    var chosenBy: String? = nil
    /// Tells the room to show a note for everyone ("السالفة تغيّرت للكل").
    var onChange: (String) -> Void = { _ in }

    private var topic: String {
        let list = category.topics
        return list[topicIndex % list.count]
    }

    var body: some View {
        VStack(spacing: GroupTheme.gutter) {
            categoryChips
            topicCard
            changeTopicButton   // anyone can ask for a new topic
        }
    }

    // MARK: Categories

    private var categoryChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(DiwaniyaCategory.allCases) { c in
                    let isOn = c == category
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) {
                            category = c
                            topicIndex = 0
                        }
                        onChange("السالفة تغيّرت للكل")
                    } label: {
                        Text(c.rawValue)
                            .font(GroupTheme.caption)
                            .foregroundStyle(isOn ? GroupTheme.buttonText : GroupTheme.textOnCard)
                            .padding(.horizontal, 16)
                            .frame(height: 32)
                            .background(isOn ? GroupTheme.button : GroupTheme.modal, in: Capsule())
                            .frame(minHeight: GroupTheme.minTouchSize)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
        .scrollIndicators(.hidden)
        .sensoryFeedback(.selection, trigger: category)
    }

    // MARK: The topic

    private var topicCard: some View {
        VStack(alignment: .leading, spacing: GroupTheme.gutter) {
            HStack {
                Text(category.rawValue)
                    .font(GroupTheme.caption)
                    .foregroundStyle(GroupTheme.buttonText)
                    .padding(.horizontal, 14)
                    .frame(height: 28)
                    .background(GroupTheme.button, in: Capsule())
                Spacer(minLength: 8)
                if let chosenBy {
                    Text(chosenBy)
                        .font(GroupTheme.caption)
                        .foregroundStyle(GroupTheme.indigo)
                        .transition(.opacity)
                }
            }
            Text(topic)
                .font(GroupTheme.body)
                .foregroundStyle(GroupTheme.buttonText)
                .fixedSize(horizontal: false, vertical: true)
                .id(topic)
                .transition(.opacity)
        }
        .padding(GroupTheme.padding)
        .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
        .background(GroupTheme.cream, in: .rect(cornerRadius: GroupTheme.radiusCard))
        .accessibilityElement(children: .combine)
    }

    private var changeTopicButton: some View {
        Button {
            withAnimation(.easeOut(duration: 0.25)) { topicIndex += 1 }
            onChange("السالفة تغيّرت للكل")
        } label: {
            HStack(spacing: 8) {
                Text("غيّر السالفة")
                Image(systemName: "arrow.triangle.2.circlepath")
            }
            .font(GroupTheme.body)
            .foregroundStyle(GroupTheme.text)
            .frame(maxWidth: .infinity)
            .frame(height: GroupTheme.mainButtonHeight)
            .background(GroupTheme.indigo, in: .rect(cornerRadius: GroupTheme.radiusButton))
        }
    }

}

#Preview("DiwaniyaTopic") {
    DiwaniyaTopicView(category: .constant(.work), topicIndex: .constant(0))
        .padding(20)
        .background(GroupBackground())
        .environment(\.layoutDirection, .rightToLeft)
        .preferredColorScheme(.dark)
}
