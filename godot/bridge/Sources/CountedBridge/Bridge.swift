import SwiftGodot

/// What Godot sees of the rules. For now one call, enough to prove the engine loads them.
@Godot
class CountedCore: RefCounted {
    @Callable
    func check(count: Int) -> String {
        coreCheck(count: count)
    }
}

#initSwiftExtension(cdecl: "swift_entry_point", types: [CountedCore.self, Layer.self, Battle.self, Game.self])
