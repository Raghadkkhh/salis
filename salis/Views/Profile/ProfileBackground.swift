//
//  ProfileBackground.swift
//  salis
//
//  خلفية «حسابي»: تدرج glowTop → navy800 → glowBottom مع توهجات خفيفة.
//

import SwiftUI

struct ProfileBackground: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(
                stops: [
                    .init(color: SalisColors.glowTop, location: 0),
                    .init(color: SalisColors.navy800, location: 0.45),
                    .init(color: SalisColors.glowBottom, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // التوهجات (⚠︎ المقاسات والشفافيات ما لها توكن — نفس قيم الهوم)
            Circle().fill(SalisColors.coral500).opacity(0.35)
                .frame(width: 280, height: 280).blur(radius: 70)
                .offset(x: -120, y: 120)
            GeometryReader { geo in
                Circle().fill(SalisColors.indigo400).opacity(0.6)
                    .frame(width: 320, height: 320).blur(radius: 80)
                    .offset(x: geo.size.width - 160, y: 420)
            }
            Circle().fill(SalisColors.yellow500).opacity(0.18)
                .frame(width: 200, height: 200).blur(radius: 70)
                .offset(x: 40, y: 700)
        }
        // مواقع ثابتة مثل التصميم، فما نخليها تنقلب مع RTL
        .environment(\.layoutDirection, .leftToRight)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

#Preview {
    ProfileBackground()
}
