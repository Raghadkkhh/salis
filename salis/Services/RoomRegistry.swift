//
//  RoomRegistry.swift
//  salis
//
//  Game Center has no list of rooms, so a wrong code would just wait forever.
//  The host writes a small "GroupRoom" record to CloudKit (public database) when the room opens,
//  and deletes it when the room closes. Before joining, the app looks for that record:
//  no record → "ما فيه غرفة بهالرقم" right away.
//  Record name: room-<code in Western digits>, field openedAt. Rooms older than 3 hours count as closed.
//

import CloudKit

enum RoomRegistry {

    private static var database: CKDatabase { CKContainer.default().publicCloudDatabase }
    private static let maxAge: TimeInterval = 3 * 60 * 60

    private static func recordID(_ code: String) -> CKRecord.ID {
        let digits = code.compactMap(\.wholeNumberValue).map(String.init).joined()
        return CKRecord.ID(recordName: "room-\(digits)")
    }

    /// The host opened the room.
    static func open(code: String) {
        Task {
            let record = CKRecord(recordType: "GroupRoom", recordID: recordID(code))
            record["openedAt"] = Date()
            do {
                _ = try await database.modifyRecords(saving: [record], deleting: [], savePolicy: .allKeys)
                print("🏠 RoomRegistry: opened \(record.recordID.recordName)")
            } catch {
                print("🏠 RoomRegistry: open failed \(error.localizedDescription)")
            }
        }
    }

    /// The room is closed (host closed it, or left it empty).
    static func close(code: String) {
        Task {
            do {
                _ = try await database.modifyRecords(saving: [], deleting: [recordID(code)])
                print("🏠 RoomRegistry: closed room-\(code)")
            } catch {
                print("🏠 RoomRegistry: close failed \(error.localizedDescription)")
            }
        }
    }

    /// Is there an open room with this code? false only when CloudKit answers "no such room":
    /// with no internet or another error the player may still try (true).
    static func exists(code: String) async -> Bool {
        do {
            let record = try await database.record(for: recordID(code))
            if let openedAt = record["openedAt"] as? Date, Date().timeIntervalSince(openedAt) > maxAge {
                print("🏠 RoomRegistry: room-\(code) is too old")
                return false
            }
            return true
        } catch let error as CKError where error.code == .unknownItem {
            print("🏠 RoomRegistry: no room \(code)")
            return false
        } catch {
            print("🏠 RoomRegistry: check failed \(error.localizedDescription), letting the player in")
            return true
        }
    }
}
