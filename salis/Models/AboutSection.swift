//
//  AboutSection.swift
//  salis
//
//  بيانات شيت «عن سلس» (6-A · 6-B · 6-C): الأقسام الثلاثة في الأكورديون.
//  طبقة Model في MVVM: نصوص بس، بدون واجهة ولا منطق.
//
//  النصوص مكتوبة كـ LocalizedStringResource عشان تنضاف تلقائياً للترجمة.
//

import SwiftUI

struct AboutSection: Identifiable {
    /// ترتيب القسم (0، 1، 2) — يستخدمه الـ ViewModel لمعرفة المفتوح
    let id: Int
    /// الرقم اللي يطلع في المربع (١ ٢ ٣)
    let number: LocalizedStringResource
    let title: LocalizedStringResource
    /// سطر تمهيدي قبل الشرائح (قسم ٢ بس)
    var intro: LocalizedStringResource? = nil
    /// الفقرات (قسم ١ و ٣)
    var paragraphs: [LocalizedStringResource] = []
    /// الشرائح (قسم ٢ بس)
    var chips: [LocalizedStringResource] = []
}

extension AboutSection {
    /// الأقسام الثلاثة بالترتيب
    static let all: [AboutSection] = [
        AboutSection(
            id: 0,
            number: LocalizedStringResource("١", comment: "رقم القسم الأول في عن سلس"),
            title: LocalizedStringResource("عن سلس", comment: "عنوان القسم الأول في شيت عن سلس"),
            paragraphs: [
                LocalizedStringResource(
                    "سلس تطبيق تمارين صوتية للشباب اللي عندهم تأتأة. يتيح لك ممارسة الكلام من خلال ألعاب قصيرة، سواء لحالك أو مع أشخاص آخرين عندهم تأتأة. يساعدك تطبّق اللي تتعلمه مع أخصائيك، وتتدرّب على التواصل في مواقف مختلفة، وتتابع تقدّمك أسبوع بأسبوع.",
                    comment: "فقرة القسم الأول (عن سلس) في شيت عن سلس"
                )
            ]
        ),
        AboutSection(
            id: 1,
            number: LocalizedStringResource("٢", comment: "رقم القسم الثاني في عن سلس"),
            title: LocalizedStringResource("الاستراتيجيات المستخدمة", comment: "عنوان القسم الثاني في شيت عن سلس"),
            intro: LocalizedStringResource("كل لعبة تدرّبك على وحدة أو أكثر من هالاستراتيجيات:", comment: "سطر تمهيدي قبل شرائح الاستراتيجيات"),
            // الترتيب مقصود: «إطالة الكلام» قصيرة فتجي جنب «البدء السهل للصوت» في نفس السطر
            chips: [
                LocalizedStringResource("البدء السهل للصوت", comment: "استراتيجية طلاقة: Easy onset"),
                LocalizedStringResource("إطالة الكلام", comment: "استراتيجية طلاقة: Prolonged speech"),
                LocalizedStringResource("التلامس النطقي الخفيف", comment: "استراتيجية طلاقة: Light articulatory contact"),
                LocalizedStringResource("التحكم في معدل الكلام", comment: "استراتيجية طلاقة: Rate control"),
                LocalizedStringResource("استمرار التصويت", comment: "استراتيجية طلاقة: Continuous phonation")
            ]
        ),
        AboutSection(
            id: 2,
            number: LocalizedStringResource("٣", comment: "رقم القسم الثالث في عن سلس"),
            title: LocalizedStringResource("الأساس العلمي", comment: "عنوان القسم الثالث في شيت عن سلس"),
            paragraphs: [
                LocalizedStringResource(
                    "تعتمد التمارين الفردية على مبادئ أساليب تشكيل الطلاقة، مثل البدء السهل للصوت، والتلامس النطقي الخفيف، وإطالة الكلام، والتحكم في معدل الكلام.",
                    comment: "الفقرة الأولى في قسم الأساس العلمي"
                ),
                LocalizedStringResource(
                    "أما المحادثات الجماعية، فتستند إلى أبحاث تشير إلى أهمية مجموعات الدعم والتواصل مع أشخاص آخرين عندهم تأتأة؛ إذ يمكن أن تتيح فرصًا لممارسة مهارات التواصل، وتبادل الخبرات، وتعزيز الثقة وتقليل تجنّب المواقف الكلامية.",
                    comment: "الفقرة الثانية في قسم الأساس العلمي"
                )
            ]
        )
    ]
}

// MARK: - Preview (للتأكد من البيانات بس)

#Preview {
    List(AboutSection.all) { section in
        VStack(alignment: .leading, spacing: SalisSpacing.xs) {
            HStack(spacing: SalisSpacing.xs) {
                Text(section.number).font(SalisFont.subtitle)
                Text(section.title).font(SalisFont.subtitle)
            }
            if let intro = section.intro {
                Text(intro).font(SalisFont.secondary).foregroundStyle(.secondary)
            }
            ForEach(Array(section.paragraphs.enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph).font(SalisFont.secondary)
            }
            ForEach(Array(section.chips.enumerated()), id: \.offset) { _, chip in
                Text("• \(String(localized: chip))").font(SalisFont.caption)
            }
        }
    }
    .environment(\.layoutDirection, .rightToLeft)
    .preferredColorScheme(.dark)
}
