# Diagrams

How this project draws its diagrams. They are [Mermaid](https://mermaid.js.org) in fenced blocks
inside Markdown files, so they are text: reviewed in a pull request, compared with `git diff`, and
changed in the same commit as the code they describe. Do not paste screenshots of diagrams that
someone will have to redraw.

## Rules

- **Say in one sentence above the diagram what it shows.** A screen reader cannot read a drawing, and
  the sentence is also what a reader needs when the rendering fails.
- **Keep it small.** About 15 nodes at most. A bigger one is two diagrams: split by concern, not by size.
- **Plain words on every node and arrow**, naming what it is (`Nginx`, `PostgreSQL`), and on an arrow
  what travels or how (`HTTPS`, `SQL`). Never colour alone as the meaning.
- **One diagram answers one question.** Pick the type from the table below.
- **No secrets, real hostnames, addresses or client names** in a diagram: it is committed and shared.
- **Update it with the change.** A diagram that is wrong is worse than none: when you change a
  service, a flow or a table, search the docs for the diagram that shows it (`grep -rn mermaid docs`).

## Which diagram for which question

| Question | Type | Lives in |
|---|---|---|
| Who and what does the system talk to? | Flowchart (context) | `docs/ARCHITECTURE.md` |
| What runs where? | Flowchart with `subgraph` (containers) | `docs/ARCHITECTURE.md` |
| Where does data cross a trust boundary? | Flowchart with `subgraph` (data flow) | `docs/THREAT_MODEL.md` |
| In what order do the parts talk for one action? | Sequence diagram | the document about that flow |
| What does the data model look like? | Entity relationship diagram: generated from the schema where you can (stage 02 of the playbook), hand-written only for a small model | `docs/ARCHITECTURE.md` |
| What states can a thing be in, and what moves it? | State diagram | the document about that thing |
| How do branches and tags become a release? | Git graph | `docs/RELEASING.md` |

## Starters

Copy a block, replace the content, keep the sentence above it. `TD` is top-down and `LR` is
left-right: choose the direction that keeps the diagram narrow.

### Flowchart (context or process)

Who uses the system and what it depends on.

```mermaid
flowchart LR
    user[Client user] -->|HTTPS| app[The application]
    operator[Operator] -->|SSH| app
    app -->|OIDC| login[Login server]
    app -->|encrypted backups| offsite[(Off-site backup)]
    uptime[External uptime check] -->|health check| app
```

### Containers (what runs where)

A `subgraph` is a boundary: here, one server.

```mermaid
flowchart TB
    subgraph host[Server: Docker Compose]
        nginx[Nginx] --> backend[Backend]
        backend --> db[(PostgreSQL)]
        prom[Prometheus] --> backend
    end
    browser[Browser] -->|HTTPS| nginx
```

### Data flow with a trust boundary

Everything outside the boundary is untrusted input.

```mermaid
flowchart LR
    client[Browser or API client] -->|HTTPS, untrusted input| nginx
    subgraph trusted[Trusted: the server]
        nginx[Nginx] --> backend[Backend: validates input]
        backend --> db[(PostgreSQL)]
    end
```

### Sequence diagram (one action, in order)

Good for an API call, a login or a deploy. `->>` is a request, `-->>` a response.

```mermaid
sequenceDiagram
    actor User
    participant App
    participant API
    User->>App: Clicks "Submit"
    App->>API: POST /api/v1/orders
    API-->>App: 201 Created
    App-->>User: Shows confirmation
```

### Entity relationship diagram (the data model)

`||--o{` means one to many. Show keys and the columns that matter, not every column.

```mermaid
erDiagram
    CUSTOMER ||--o{ ORDER : places
    CUSTOMER {
        int id PK
        string name
        string email
    }
    ORDER {
        int id PK
        int customer_id FK
        date created_at
    }
```

### State diagram (a lifecycle)

For anything with states and rules about moving between them, such as a deploy.

```mermaid
stateDiagram-v2
    [*] --> Deploying
    Deploying --> Verifying: images started
    Verifying --> Live: all checks pass
    Verifying --> RolledBack: a check fails
    Live --> [*]
    RolledBack --> [*]
```

### Git graph (branches to a release)

```mermaid
gitGraph
    commit id: "main"
    branch feat/example
    commit id: "change"
    commit id: "test"
    checkout main
    merge feat/example
    commit id: "tag v1.0.0" tag: "v1.0.0"
```

## Viewing and editing

- GitHub draws the blocks in any Markdown file, including in pull requests.
- In VS Code, `Ctrl+K V` (`Cmd+K V` on a Mac) opens the Markdown preview beside the file. The built-in
  preview does not draw Mermaid: install an extension that does (for example "Markdown Preview
  Mermaid Support", or the Mermaid Chart extension). Extensions change; the block itself stays the same.
- The live editor at mermaid.js.org shows an error at the line that is wrong, which is the fastest
  way to fix a broken diagram.

The playbook that generated this project checks that the diagrams in the template draw, so a
starter copied from here is valid. Your own diagrams are checked by looking at them.

## Limits

- **Word and PDF.** Pandoc, which the playbook uses to build Word and PDF editions, does not draw
  Mermaid: a block comes out as code text, not a picture. If you export these documents for someone,
  take the picture from GitHub's rendering or the live editor (it can save the drawing as an image)
  and put it in the export, with the sentence that explains it. The Markdown file stays the source.
- **Mermaid versions differ.** Newer diagram types and options may not draw in an older viewer. The
  starters here use the long-standing types (flowchart, sequence, entity relationship, state, git graph).
- **Layout is automatic.** Mermaid decides where nodes go. If you need exact placement, draw it in
  a whiteboard tool, keep the source file in the repo, and still write the sentence above it.
