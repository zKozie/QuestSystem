# QuestSystem

A standalone, server-authoritative quest tracker. **The server owns every number** —
it gives quests, folds progress, and validates claims. **The client only fetches and
displays** — it asks for its quest state, receives a tight numeric `buffer`, and joins
it against a local static index to build the on-screen list.

The split is deliberate: the *saveable* data is **all numbers** (`questId → {progress,
state}`) and is the only thing that ever crosses the wire or would reach a DataStore.
The *descriptive* data (names, goals, rewards) lives only in `Shared/QuestIndex` and is
**never transmitted** — the client already has it, so a fetch ships ~7 bytes per quest.

---

## Quest types

| Type           | Value | Meaning |
|----------------|-------|---------|
| `Permanent`    | 1     | Achievable once. Once claimed it stays `Claimed` forever. |
| `NotPermanent` | 2     | Repeatable, smaller rewards. Intended to be pruned weekly. |

> **Weekly prune is out of scope** (per spec). When you add it, clear every entry whose
> `QuestIndex[id].questType == NotPermanent`; `Permanent` entries are left untouched.

---

## Layout (DataModel)

```
ReplicatedStorage.Shared.QuestSystem   (ModuleScript — facade: InitServer / InitClient)
├─ Shared                  (Folder — replicated; client reads these directly)
│  ├─ Types                (all public types; numeric save shapes + views)
│  ├─ Signal               (minimal standalone signal class)
│  ├─ Shared               (THE single shared file: key dictionaries + signal instances)
│  ├─ QuestIndex           (static QuestDefinition per numeric id — never serialized)
│  ├─ Serializer           (buffer pack / unpack of the numeric save; versioned)
│  └─ Processor            (pure: clone, fillMissing, buildView + claimable)
├─ Server                  (ModuleScript — authority)
│  ├─ init                 (give / progress / claim; the single RemoteFunction; Init)
│  ├─ Store                (per-player numeric save; scoped getters / setters)
│  └─ Progression          (key table: Increment / Complete / Highest + state resolve)
└─ Client                  (ModuleScript)
   └─ init                 (Init; fetch → unpack → buildView; claim)
```

`Shared` is a plain **Folder** (no `init`), so its modules are required as
`script.Parent.Shared.<Name>`. `Server` and `Client` are **ModuleScripts** (`init.luau`
roots) and are required as the folder name only — `require(script.Server)`, never
`require(script.Server.init)`.

---

## Data flow (a fetch)

```
client :fetch()  ──InvokeServer(ACTION.Fetch)──►  server
                                                   Store.get(player)
                                                   Processor.clone(save)      -- deep clone
                                                   Processor.fillMissing()    -- add Locked defaults
                                                   Serializer.pack()          -- → buffer
client  ◄──────────────── buffer ──────────────────┘
Serializer.unpack(buffer)                          -- → numeric save
Processor.buildView(save)                          -- join QuestIndex → views + claimable
```

The server processes (clone → fill) and ships numbers; the client finishes the merge
(`buildView`) so names/descriptions never travel. `claimable` is every view whose
`state == Completed`.

---

## API

```lua
local QuestSystem = require(ReplicatedStorage.Shared.QuestSystem)
local Shared = require(ReplicatedStorage.Shared.QuestSystem.Shared.Shared)

-- Server (once, from a Server Script):
local server = QuestSystem.InitServer()

-- Give quests via onPlayerReady, never directly off PlayerAdded: the save loads on
-- join and give/progress/claim assert it exists. onPlayerReady fires after the load
-- for every current and future player, so it never races data-load.
server.onPlayerReady(function(player)
    server.give(player, 1)        -- create + activate quest 1
end)

server.progress(player, 1, 3)     -- fold a reported amount (server-driven only)
server.claim(player, 1)           -- validate + grant; returns true on success

Shared.QuestCompleted:Connect(function(player, questId) end)
Shared.QuestClaimed:Connect(function(player, questId, reward) end)

-- Client (once, from a LocalScript):
local client = QuestSystem.InitClient()

local processed = client.fetch()  -- { views = {...}, claimable = {...} }
client.claim(1)                   -- request a claim
```

- `give` **creates and activates** in one call; it never downgrades a quest already past
  `Locked` (so a claimed Permanent quest is safe to re-give).
- `progress` is **server-only** — it is not exposed on the RemoteFunction. Drive it from
  your own game events.

---

## Progression inputs

| Kind        | Value | Effect on stored progress (clamped to `goal`) |
|-------------|-------|-----------------------------------------------|
| `Increment` | 1     | `progress += reported` |
| `Complete`  | 2     | `progress = goal` (one-shot completion) |
| `Highest`   | 3     | `progress = max(progress, reported)` |

State advances `Active → Completed` automatically when `progress` reaches `goal`;
`QuestCompleted` fires exactly once on that transition.

---

## Networking

**One element** — a single `RemoteFunction`, `ReplicatedStorage.QuestRemote`,
multiplexed by an `ACTION` key:

| Action  | Value | Direction       | Payload   | Returns |
|---------|-------|-----------------|-----------|---------|
| `Fetch` | 1     | client → server | —         | `buffer` (packed save) |
| `Claim` | 2     | client → server | `questId` | `boolean` (granted?) |

Progression is never a network action — only the server folds progress.

---

## Serialization (`buffer`)

Fixed-width, version-headered layout:

```
[ u8 version ][ u16 count ]( u16 questId, u32 progress, u8 state ) × count
```

3-byte header + 7 bytes per quest. Use `buffer` only at this boundary — the live
working data stays as Luau tables so progression logic remains readable.

> **DataStore note (not implemented):** persistence stops at `Store` (in-memory). To
> persist, pack to a `buffer` and store it; if you stringify with `buffer.tostring`,
> base64-encode first (raw bytes are not UTF-8-safe). Bump `VERSION` in `Serializer`
> when the layout changes and migrate old blobs on read.

---

## Security

- **Server-authoritative.** Clients can only `Fetch` and `Claim`; they can never report
  progress.
- `claim` validates the quest exists, the player has an entry, and its state is exactly
  `Completed` — so incomplete and double claims both fail.
- The handler uses the invoking `player`; it never trusts a client-supplied identity.
- Source is readable here in `ReplicatedStorage`. Move `Server/` to `ServerScriptService`
  to hide it — only `Shared/` and `Client/` need to replicate.
