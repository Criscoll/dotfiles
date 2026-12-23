# Diagram Design Principles

Load this before drafting an architecture, system, infrastructure, or
multi-component diagram. Skip it for trivial sketches (<5 nodes) or syntax-only
edits.

## 1. Scope by one question and one zoom level

Before writing diagram code, name the single question the diagram answers (e.g.
*"What happens between a user clicking Pay and the order marking paid?"*). Keep
only nodes and edges that participate in that answer; leave adjacent services,
retries, and edge cases out unless they are part of the question. If the purpose
needs two verbs or mixes structure with runtime order, split it into two
diagrams.

Pick one C4 abstraction level per diagram so readers aren't decoding business
context and Redis internals on the same canvas:

| Level | Shows | Audience | When to use |
|---|---|---|---|
| **Context** | Your system as one box, its users, and external systems | Everyone | Orienting a reader or scoping boundaries |
| **Container** | Deployable units (apps, APIs, databases, queues, workers) and how they talk | Engineers, ops, security | Default for most system diagrams |
| **Component** | Major internal modules inside one container | Developers in that service | Only when one container's internals matter |
| **Deployment** | Hosts, clusters, networks, VPCs, and where containers run | SRE, infra, security | Infra, networking, failover, or trust boundaries |

**Separate static structure from runtime flow.** A box-and-arrow architecture
diagram shows *what exists and what depends on what*; a sequence diagram shows
*how one request moves over time*. When a topic needs both (request lifecycles,
agent loops, auth handshakes), produce a **pair**: a static architecture diagram
in `d2` plus a dynamic sequence diagram in `mermaid`.

## 2. Make the diagram stand alone

A reader should grasp the diagram without accompanying prose:

- **Title:** state the diagram type and scope (e.g. *Container diagram — Billing service*).
- **Element labels:** give each node a clear domain name, and add its role or
  technology when it clarifies how the system works (e.g. `Orders DB (Postgres)`
  rather than just `db`). Prefer domain terms over internal class names unless
  the exact identifier matters.
- **Key/legend:** if you use more than two visual styles (colours, border
  styles, dashed lines, shapes), add a small legend block or note explaining
  what each means. Explain non-obvious acronyms.

## 3. Visual encoding (Physics of Notations)

Visual syntax carries meaning faster than text when each visual choice maps to
a real semantic difference:

- **1:1 mapping (Semiotic Clarity):** one shape or colour means one kind of
  thing across the whole diagram. Don't use identical plain rectangles for
  databases, queues, external APIs, and internal services, and don't add
  colours or icons purely for decoration.
- **Meaningful shapes (Semantic Transparency):** pick shapes whose form suggests
  their role — in `d2`: `person` for actors, `cylinder` for databases, `queue`
  for brokers/queues, `hexagon` for gateways/proxies, `cloud` for external SaaS;
  in `mermaid`: `([stadium])` for actors/entry, `[(cylinder)]` for databases,
  `{{hexagon}}` for queues/gateways.
- **Graphic economy:** limit styling to 3–5 semantic classes (e.g. internal
  service, data store, external dependency, async boundary). Too many colours
  force the reader to keep checking the legend.
- **Dual coding:** pair visual cues with text rather than relying on colour or
  line style alone (e.g. dashed line *plus* `"publishes event (async)"`), so
  the diagram still works in greyscale or for colour-blind readers.

## 4. Arrows, flow, and boundaries

- **Single-ended directional arrows:** draw arrows from initiator (caller) to
  dependency (callee), or in the direction of data flow. Avoid bidirectional
  `<->` arrows because they hide who initiates the call; when both directions
  matter, draw two separate labelled arrows or annotate request/response
  explicitly.
- **Specific verb labels + protocol:** an unlabelled arrow only says "connected".
  Label every edge with a concrete action verb consistent with its direction
  (avoid vague *"Uses"*), and include the protocol/tech across process
  boundaries (`HTTPS/JSON`, `SQL`, `gRPC`, `AMQP`).
- **Distinguish sync vs async:** use solid arrows for synchronous calls and
  dashed arrows (`style.stroke-dash: 3` in `d2`, `-.->` in `mermaid`) for
  asynchronous events, callbacks, or background jobs.
- **One dominant reading direction:** pick `right` (`LR`) for pipelines and
  request flows or `down` (`TD`) for layered architectures so the eye scans
  linearly instead of hunting back and forth.
- **Accurate boundaries:** containers and subgraphs imply ownership, network
  location, or trust boundaries. Don't place a managed/external service inside a
  private VPC or host box if it is actually reached across a boundary.

## 5. Named anti-patterns to avoid

| Anti-pattern | Why it fails | Fix |
|---|---|---|
| **Box-and-line soup** | >20 nodes or ungrouped components overwhelm working memory | Group into containers/subgraphs, or split by question |
| **Mixed zoom levels** | Combining business actors with low-level config/classes confuses every audience | Pick one C4 level; push detail into a second diagram |
| **Static + time hybrid** | Numbered steps overlaid on a dense topology become unreadable | Pair a `d2` architecture diagram with a `mermaid` sequence diagram |
| **Unlabelled or `"Uses"` arrows** | Reader can't tell what flows or why the dependency exists | Label with action verb + protocol across process boundaries |
| **Decorative rainbow styling** | Colours without a semantic rule add noise instead of hierarchy | Restrict to 3–5 semantic classes (use `classes:` in `d2`) and add a legend |
| **False containment** | Drawing an external API inside a private network box misleads ops/security | Place external dependencies outside the boundary with an explicit edge |
