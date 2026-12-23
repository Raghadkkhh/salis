//
//  PlayerAvatar.swift
//  salis
//
//  The six player avatars (Assets › Avatars › Avatar1…Avatar6).
//  1–3 boys, 4–6 girls. Shared by the group games and the profile screen (حسابي).
//

import SwiftUI

enum Avatar: Int, CaseIterable, Identifiable {
    case boyShemagh = 1, boyHoodie, boyGlasses
    case girlHijab, girlLongHair, girlHeadphones

    var id: Int { rawValue }
    var imageName: String { "Avatar\(rawValue)" }
}

struct PlayerAvatar: View {
    let avatar: Avatar
    var size: CGFloat = 48

    var body: some View {
        Image(avatar.imageName)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(Circle())
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        ForEach(Avatar.allCases) { PlayerAvatar(avatar: $0) }
    }
    .padding()
    .background(SalisColors.navy800)
}
