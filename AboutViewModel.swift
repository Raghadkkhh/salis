//
//  AboutViewModel.swift
//  salis
//
//  منطق شيت «عن سلس»: أي قسم مفتوح في الأكورديون.
//  طبقة ViewModel في MVVM.
//

import SwiftUI

@Observable
final class AboutViewModel {
    let sections: [AboutSection]

    /// القسم المفتوح حالياً — nil يعني كلها مسكّرة. الافتراضي: القسم الأول (6-A)
    private(set) var openSection: Int?

    init(sections: [AboutSection] = AboutSection.all, openSection: Int? = 0) {
        self.sections = sections
        self.openSection = openSection
    }

    func isOpen(_ id: Int) -> Bool {
        openSection == id
    }

    /// يفتح القسم ويسكّر الباقي. لو ضغط على المفتوح نفسه يتسكّر (فتصير كلها مسكّرة)
    func toggle(_ id: Int) {
        openSection = (openSection == id) ? nil : id
    }
}
