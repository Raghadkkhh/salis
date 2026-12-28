//
//  CloudContent.swift
//  salis
//
//  The Taboo words and the Diwaniya topics come from CloudKit (public database):
//  TabooCard (card-001 …) with word + forbidden, DiwaniyaTopic (topic-001 …) with category + question.
//  If there is no internet or nothing comes back, the lists inside the app are used,
//  so the games always work.
//

import CloudKit

enum CloudContent {
    /// The app's default container: the first iCloud container in the entitlements.
    /// The shared project uses iCloud.com.salis.app; a teammate building with their own team
    /// uses theirs, so the app never asks for a container it isn't signed for.
    private static var container: CKContainer { CKContainer.default() }

    /// Taboo words to play with. Starts with the app's list, replaced by CloudKit's when it arrives.
    private(set) static var tabooWords: [TabooWord] = TabooWordList.all
    /// Diwaniya topics per category from CloudKit. Empty means use the app's list.
    private(set) static var topics: [DiwaniyaCategory: [String]] = [:]

    private static var loaded = false

    /// Called once when the app opens. Fetches by record name, so it needs no query index.
    static func load() async {
        guard !loaded else { return }
        loaded = true
        let db = container.publicCloudDatabase

        let cardIDs = (1...200).map { CKRecord.ID(recordName: String(format: "card-%03d", $0)) }
        if let results = try? await db.records(for: cardIDs) {
            let words: [TabooWord] = cardIDs.compactMap { id in
                guard case .success(let r) = results[id],
                      let word = r["word"] as? String,
                      let forbidden = r["forbidden"] as? [String],
                      !word.isEmpty else { return nil }
                return TabooWord(word: word, forbidden: forbidden)
            }
            if words.count >= 20 { tabooWords = words }
        }

        let topicIDs = (1...100).map { CKRecord.ID(recordName: String(format: "topic-%03d", $0)) }
        if let results = try? await db.records(for: topicIDs) {
            var byCategory: [DiwaniyaCategory: [String]] = [:]
            for id in topicIDs {
                guard case .success(let r) = results[id],
                      let raw = r["category"] as? String,
                      let category = DiwaniyaCategory(rawValue: raw),
                      let question = r["question"] as? String,
                      !question.isEmpty else { continue }
                byCategory[category, default: []].append(question)
            }
            // Use CloudKit's topics only if every category has at least one.
            if DiwaniyaCategory.allCases.allSatisfy({ !(byCategory[$0] ?? []).isEmpty }) {
                topics = byCategory
            }
        }
    }
}

extension DiwaniyaCategory {
    /// CloudKit's topics for this category, or the app's list.
    var topics: [String] {
        CloudContent.topics[self] ?? localTopics
    }
}
