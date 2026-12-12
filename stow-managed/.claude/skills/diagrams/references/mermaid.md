# Mermaid syntax reference (tested on mermaid-cli 12.2)

Full docs: https://mermaid.js.org/intro/. The first line declares the diagram type. One diagram per `.mmd` file.

## Flowchart

```mermaid
flowchart LR
  user([User]) --> api[API]
  api -->|SQL| db[(Postgres)]
  api -.->|async| q{{Queue}}
  subgraph Workers
    w1[worker-1]
    w2[worker-2]
  end
  q --> w1 & w2
```

Direction: `TD`/`TB`, `LR`, `RL`, `BT`. Node shapes: `[rect]`, `(rounded)`, `([stadium])`, `[(cylinder)]`, `((circle))`, `{diamond}`, `{{hexagon}}`, `>flag]`. Edges: `-->`, `---`, `-.->`, `==>`, `--o`, `--x`, labels `-->|text|`.

## Sequence

```mermaid
sequenceDiagram
  autonumber
  actor U as User
  participant A as API
  participant D as DB
  U->>A: POST /login
  activate A
  A->>D: SELECT user
  D-->>A: row
  alt valid password
    A-->>U: 200 + token
  else invalid
    A-->>U: 401
  end
  deactivate A
  Note over U,A: token cached client-side
```

Arrows: `->>` solid, `-->>` dashed reply, `-x` lost, `-)` async. Blocks: `alt/else/end`, `opt`, `loop`, `par/and`, `critical`, `break`, `rect rgb(...)`.

## ER

```mermaid
erDiagram
  USER ||--o{ ORDER : places
  ORDER ||--|{ LINE_ITEM : contains
  USER {
    int id PK
    string email UK
  }
  ORDER {
    int id PK
    int user_id FK
  }
```

Cardinality: `||` exactly one, `o|` zero or one, `}o` zero or more, `}|` one or more.

## State

```mermaid
stateDiagram-v2
  [*] --> Pending
  Pending --> Running: start
  Running --> Done: ok
  Running --> Failed: error
  Failed --> Pending: retry
  Done --> [*]
```

## Class

```mermaid
classDiagram
  class Account {
    +String id
    +deposit(amount) bool
  }
  Account <|-- Savings
  Account "1" --> "*" Transaction
```

## Gantt

```mermaid
gantt
  title Release plan
  dateFormat YYYY-MM-DD
  section Build
    Design     :done, d1, 2026-12-01, 5d
    Implement  :active, i1, after d1, 10d
  section Ship
    Release    :milestone, after i1, 0d
```

## Others (first lines)

- `timeline` — `title X` then `2026 : event : event`
- `mindmap` — indentation defines the tree; root on line 2
- `gitGraph` — `commit`, `branch feat`, `checkout feat`, `merge feat`
- `pie title Spend` — `"Rent" : 45`
- `quadrantChart`, `xychart-beta`, `sankey-beta`, `journey`, `block-beta`, `architecture-beta`

## Gotchas

- Node labels containing brackets or parens (`(`, `)`, `[`, `]`, `{`, `}`) must be quoted: `a["f(x): y"]`. Unquoted, the bracket ends the node shape and the parse fails. Colons and `#` are fine unquoted.
- `end` as a node id breaks flowcharts (it closes a subgraph). Use `End` or `done`.
- Node ids are the part before the bracket; reuse the id, not the label, in later edges.
- `%%` starts a comment line.
- ER entity names: use `LINE_ITEM` or `LINE-ITEM`, never spaces.
- Parse errors come back as `Parse error on line N` with a caret under the offending token, followed by a stack trace you can ignore.
