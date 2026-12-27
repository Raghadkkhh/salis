//
//  HomeViewModel.swift
//  salis
//
//  حالة الصفحة الرئيسية: الألعاب، اللعبة اللي في النص، تقدّم الأسبوع، والتنقل.
//  طبقة ViewModel في MVVM: الـ Views تقرأ منه وتنادي دواله، وما تغيّر البيانات بنفسها.
//

import SwiftUI

/// الأماكن اللي تفتحها الهوم (placeholders لين تجهز الشاشات)
enum HomeRoute: Hashable {
    /// شاشة بداية اللعبة (8-A, 9-A, 10-A, 11-A)
    case gameIntro(GameKind)
    /// الملف الشخصي (7-A)
    case profile
}

@Observable
final class HomeViewModel {

    // MARK: - البيانات

    let games: [Game]
    var week: [DayProgress]

    /// رقم اللعبة اللي في نص الكاروسيل (0 = الأولى، على اليمين)
    private(set) var selectedIndex: Int = 0

    // MARK: - التنقل

    /// مسار NavigationStack — يتعبى لما نفتح لعبة أو الملف الشخصي
    var path: [HomeRoute] = []
    /// شيت «عن سلس» (6-A)
    var isAboutPresented = false
    /// اللعبة الفردية المفتوحة (العصفور والسيارة) — تنفتح ملء الشاشة بدل الدفع،
    /// لأن عندهم تنقّل وصوت خاص فيهم وكانوا يعلّقون داخل NavigationStack الهوم
    var soloGame: GameKind?

    init(games: [Game] = Game.all, week: [DayProgress] = DayProgress.currentWeek()) {
        self.games = games
        self.week = week
    }

    // MARK: - السلسلة

    /// يقرا التقدم الأسبوعي من جديد — بعد ما يرجع من لعبة، أو لما يتغير اليوم والتطبيق مفتوح.
    /// (التسجيل نفسه تسويه اللعبة: DailyActivity.recordPractice())
    func refreshWeek() {
        week = DayProgress.currentWeek()
    }

    // MARK: - قراءة

    var selectedGame: Game { games[selectedIndex] }

    func isSelected(_ index: Int) -> Bool { index == selectedIndex }

    // MARK: - الكاروسيل

    /// ينقل لأي لعبة (مثلاً لما يُضغط كرت جانبي)
    func select(_ index: Int) {
        guard games.indices.contains(index) else { return }
        selectedIndex = index
    }

    /// اللعبة اللي بعدها (سحب للتالي)
    func selectNext() { select(selectedIndex + 1) }

    /// اللعبة اللي قبلها (سحب للسابق)
    func selectPrevious() { select(selectedIndex - 1) }

    /// لما يُضغط كرت: الجانبي ينتقل للنص، واللي في النص يفتح اللعبة
    func cardTapped(at index: Int) {
        if index == selectedIndex {
            let kind = games[index].kind
            if kind == .plane || kind == .road {
                soloGame = kind
            } else {
                path.append(.gameIntro(kind))
            }
        } else {
            select(index)
        }
    }

    // MARK: - الشريط العلوي

    func avatarTapped() { path.append(.profile) }

    func infoTapped() { isAboutPresented = true }
}

// MARK: - Preview (للتأكد من المنطق)

private struct HomeViewModelPreview: View {
    @State private var viewModel = HomeViewModel()

    var body: some View {
        VStack(spacing: SalisSpacing.md) {
            Text(viewModel.selectedGame.title)
                .font(SalisFont.title1)
                .foregroundStyle(SalisColors.indigo50)

            Text("اللعبة \(viewModel.selectedIndex + 1) من \(viewModel.games.count)")
                .font(SalisFont.secondary)
                .foregroundStyle(SalisColors.indigo100)

            HStack(spacing: SalisSpacing.sm) {
                Button("السابقة") { viewModel.selectPrevious() }
                Button("التالية") { viewModel.selectNext() }
                Button("افتح") { viewModel.cardTapped(at: viewModel.selectedIndex) }
            }
            .buttonStyle(.bordered)
            .tint(SalisColors.yellow500)

            Text("path: \(viewModel.path.count)")
                .font(SalisFont.caption)
                .foregroundStyle(SalisColors.indigo200)
        }
        .padding(SalisSpacing.screenMargin)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SalisColors.navy800)
        .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview {
    HomeViewModelPreview()
}
