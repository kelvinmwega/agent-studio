# Agent Operating Framework
> How Kai and {{USER_NAME}} operate together — and how agents interface with the digital world.

*Last updated: 2026-05-02*

---

## 0. The Interface Model (First Principles)

Before the tooling, the mental model. Humans reach the internet through biological sensory interfaces — screens, keyboards, speakers. Agents have two primitive interfaces:

| Primitive | Human Equivalent | Agent Implementation |
|---|---|---|
| **Context Window** | Sensory organs + working memory | The bounded, on-demand perception field — everything the agent "sees" arrives here as tokens |
| **Tool Calls / Function Calls** | Hands + motor control | Structured text outputs that trigger actions: HTTP, shell exec, browser, messaging |

Everything in this document is a layer built on top of those two primitives.

Key difference from humans: agents are **pull-based and stateless**. No ambient awareness. No passive perception. Only what's explicitly injected into the context window exists. Every memory system, context provider, and heartbeat mechanism is compensating for this.

---

## 1. APIs

The agent's window to external data and services. Prioritise **LLM-native APIs** — ones that return clean, token-efficient JSON rather than raw HTML requiring additional parsing.

### 1.1 Search & Research

| API | Strengths | Best For |
|---|---|---|
| **Tavily** | Built for LLMs — clean parsed content, handles scraping | RAG pipelines, research agents, news retrieval |
| **Brave Search API** | Independent index, privacy-first | General search, no Google dependency |
| **Perplexity API** | Web + document retrieval with citations | Grounded answers, fact-checking |
| **SerpApi** | Structured Google results (organic, news, maps) | When you need Google-specific verticals |
| **Google Scholar API** | Academic-grade retrieval | Research, technical papers |

**Our setup:** OpenClaw uses Brave/Gemini grounding for `web_search`. For deep research tasks, spawn a sub-agent with Tavily access.

### 1.2 Action & Execution

| API / Tool | Purpose |
|---|---|
| **Playwright / Puppeteer** | Browser automation — navigate, click, scrape, fill forms |
| **E2B** | Sandboxed cloud code execution — safe Python/Node runtime for agents |
| **MultiOn** | Delegate web tasks (booking, ordering) via agent browser API |
| **Composio** | 100+ pre-built SaaS integrations (GitHub, Slack, Gmail etc.) with managed auth |

**Our setup:** OpenClaw `exec` tool covers shell execution. Browser automation via the `browser-automation` skill (Playwright). For safe untrusted code, E2B is the pattern to reach for.

### 1.3 Data & Utility

| API | Domain |
|---|---|
| **GNews API** | News articles — used in NewsPulse |
| **OpenF1 API** | F1 telemetry + race data — used in F1 Companion |
| **OpenWeatherMap / Open-Meteo** | Weather, no API key required for Open-Meteo |
| **Plaid** | Financial data |
| **Stripe** | Payments |

### 1.4 AI Model APIs

| Provider | Models | Notes |
|---|---|---|
| **Anthropic** | claude-sonnet-4-6, claude-opus-4-8 | Primary — Kai runs on Sonnet; agents on Opus |
| **Google Gemini** | gemini-2.5-flash, gemini-2.5-pro, gemini-3.x | Fast research, summarisation, grounding |
| **OpenAI** | gpt-4o, o1, gpt-image-1 | Vision, image generation |

**Our model aliases:** `sonnet`, `opus`, `gemini-flash`, `gemini-pro`, `gemini-pro-31`

---

## 2. Tools

The agent's actuators. Mapped to what we actually have available.

### 2.1 Core Tool Categories

```
TOOL CATEGORY          EXAMPLES                        OUR IMPLEMENTATION
─────────────────────────────────────────────────────────────────────────
Shell / OS             exec, file r/w, git, npm        exec + read/write/edit tools
Browser                navigate, click, scrape         browser-automation skill (Playwright)
File System            read, write, edit files         read/write/edit tools
Search                 web search, academic            web_search + web_fetch tools
Vision                 screenshot analysis, OCR        image tool (multimodal)
Code Execution         run scripts, test suites        exec with pty=true for interactive
Memory I/O             read/write memory files         memory_get + memory_search tools
Media Generation       images, music, video            image_generate, music_generate, video_generate
Session Management     spawn, steer, kill sub-agents   sessions_spawn + subagents tools
```

### 2.2 OpenClaw Tool Reference (Our Native Stack)

| Tool | What It Does |
|---|---|
| `exec` | Shell commands — git, npm, terraform, any CLI |
| `read` / `write` / `edit` | File system operations |
| `web_search` | Brave/Gemini-grounded web search |
| `web_fetch` | Fetch and extract readable content from URLs |
| `image` | Analyse images with vision model |
| `image_generate` | Generate images |
| `memory_search` | Semantic search across MEMORY.md + daily notes + session transcripts |
| `memory_get` | Exact line-range extraction from memory files |
| `sessions_spawn` | Spawn isolated or forked sub-agents |
| `sessions_send` | Send messages to running sessions |
| `subagents` | List, steer, or kill spawned sub-agents |
| `session_status` | Model, usage, cost, reasoning state |
| `process` | Manage background exec sessions |
| `video_generate` | Generate videos |
| `music_generate` | Generate audio/music |

### 2.3 Claude Code Tool Stack (Coding Sessions)

When work goes to Claude Code (via ACP), the following MCP servers are always available:

| MCP Server | Purpose |
|---|---|
| `sequential-thinking` | Step-by-step reasoning for complex problems |
| `context7` | Up-to-date library docs (kills hallucinated APIs) |
| `shadcn` | shadcn/ui component search, install, live docs |
| `aws-docs` | Official AWS documentation |
| `aws-core` | AWS core utilities |
| `terraform` | Terraform docs, resource lookup, plan assist |
| `filesystem` | Scoped file access to `~/Documents/Projects/{{STUDIO_NAME}}/` |

**Routing rule:** Always include `sequential-thinking + context7 + shadcn` for UI tasks; `aws-docs + terraform` for infra tasks.

---

## 3. Context Providers

How information gets into the context window — the agent's "perception pipeline."

### 3.1 Types of Context

```
TYPE               DESCRIPTION                              PERSISTENCE
────────────────────────────────────────────────────────────────────────
System Prompt      Identity, rules, persona, capabilities   Per-session (injected fresh)
Injected Files     SOUL.md, USER.md, MEMORY.md, TOOLS.md   Per-session (loaded at startup)
User Message       The current request                      Ephemeral
Tool Results       Output from exec, web_search etc.        Within-session
RAG Retrieval      Semantically relevant chunks pulled in   On-demand
Session History    Prior turns in this conversation         Growing, bounded by window
Sub-agent Reports  Outputs from spawned agents              Returned to parent context
```

### 3.2 Model Context Protocol (MCP)

MCP is Anthropic's open standard for connecting agents to data sources and tools. It eliminates custom integrations — one protocol, many connectors.

**How it works:**
- MCP Server exposes resources (data) and tools (actions) over a standardised interface
- Agent (MCP Client) discovers and calls these at runtime
- Result lands in context window as a tool call result

**MCP Servers we run (Claude Code scope):** See Section 2.3 above.

**MCP as context provider:** The `context7` server is a live MCP context provider — it pulls current library docs into context on demand, replacing stale training data. This is the pattern for any fast-moving domain.

### 3.3 RAG (Retrieval-Augmented Generation)

When the knowledge base is too large for the context window, RAG lets the agent retrieve only what's relevant.

```
Query → Embedding → Vector Search → Top-K Chunks → Inject into Context → Generate
```

**Components:**
- **Embedding model:** Converts text to vector representations
- **Vector store:** Pinecone, pgvector (PostgreSQL), Redis, Chroma (local)
- **Retriever:** Semantic similarity search — finds relevant chunks by meaning, not keywords
- **Reranker (optional):** Second pass to improve relevance ordering

**Our current RAG:** `memory_search` is our lightweight RAG — it semantically searches MEMORY.md + daily notes + session transcripts and returns the most relevant passages. For project-scale RAG (e.g., large codebase Q&A), pgvector on our existing PostgreSQL is the natural fit.

### 3.4 Dynamic Context Injection

Patterns for getting live data into the context window before generation:

| Pattern | How | When |
|---|---|---|
| **File injection** | Read file → include in prompt | Config, reference docs, state |
| **API prefetch** | Fetch API → summarise → inject | Live data (weather, prices, calendar) |
| **Tool-first** | Agent calls tool mid-turn | When data needs are query-dependent |
| **Heartbeat polling** | Scheduled pre-fetch into HEARTBEAT.md | Ambient awareness substitute |

---

## 4. Memory

The biggest architectural difference between a stateless LLM and a capable agent. Agents need all four memory types to operate like a real teammate.

### 4.1 The Four Memory Types

```
TYPE            SCOPE              STORAGE           OUR IMPLEMENTATION
────────────────────────────────────────────────────────────────────────────────
Working         Current task       Context window    Active conversation + tool results
Episodic        Past events        Files / DB        memory/YYYY-MM-DD.md (daily logs)
Semantic        Facts / concepts   Files / Vector    MEMORY.md (curated long-term)
Procedural      Skills / how-to    Prompt / Code     SKILL.md files + AGENTS.md patterns
```

**Working memory** → context window. Ephemeral. Lost at session end.

**Episodic memory** → `memory/YYYY-MM-DD.md`. Raw logs of what happened. Session notes, decisions, tool outputs. The journal.

**Semantic memory** → `MEMORY.md`. Distilled understanding — who {{USER_NAME}} is, what projects exist, key decisions, preferences. The knowledge base. Curated from episodic.

**Procedural memory** → skill files + AGENTS.md. How to do things. Survives sessions because it's code, not state.

### 4.2 Memory Lifecycle

```
Session Happens
      ↓
Write to memory/YYYY-MM-DD.md (episodic — raw)
      ↓
Periodic maintenance (heartbeat): review daily notes
      ↓
Promote significant learnings → MEMORY.md (semantic — curated)
      ↓
Retire stale entries from MEMORY.md
```

**Rule:** Mental notes don't survive session restarts. If it matters, it goes in a file.

### 4.3 Memory Retrieval

| Need | Tool | How |
|---|---|---|
| "What did we decide about X?" | `memory_search` | Semantic similarity search across all memory files |
| "What's on line 42 of MEMORY.md?" | `memory_get` | Exact line extraction |
| "What happened yesterday?" | `read memory/YYYY-MM-DD.md` | Direct file read |

### 4.4 External Memory Options (Beyond Files)

For larger-scale or multi-agent memory:

| Tool | Type | Use Case |
|---|---|---|
| **Mem0** | Multi-level memory API | User/session/agent state across apps |
| **Pinecone** | Vector DB | Semantic retrieval at scale |
| **pgvector** | Postgres extension | Embedded in existing RDS (our natural fit) |
| **Redis** | Fast key-value + vector | Low-latency session state |
| **Cognee** | Graph + vector hybrid | Entity-relationship memory (structured recall) |
| **Supermemory** | Hosted Memory API | Persistent user-level memory across sessions |

**Recommendation for {{STUDIO_NAME}} projects:** pgvector on our existing Aurora/RDS setup is the path of least resistance. We already have the infrastructure.

---

## 5. Prompts

The programming language for agent behaviour. The difference between a good agent and a great one is almost entirely prompt architecture.

### 5.1 Core Prompting Patterns

#### ReAct (Reasoning + Acting)
The foundational pattern for tool-using agents.

```
Thought: What do I need to find out?
Action: [tool call]
Observation: [tool result]
Thought: What does this tell me? What next?
Action: [next tool call]
...
Final Answer: [synthesised response]
```

**When:** Any multi-step task requiring tool use. The cycle makes reasoning explicit and debuggable.

#### Chain-of-Thought (CoT)
Force explicit reasoning steps before answering.

```
"Think through this step by step before giving your final answer."
"Before coding, outline: (1) data shapes, (2) edge cases, (3) approach."
```

**When:** Complex reasoning, architecture decisions, debugging. Combine with ReAct for agentic tasks.

#### Few-Shot Prompting
Include examples of the desired output format/style in the prompt.

```
"Here are two examples of the format I want:
Example 1: [input] → [output]
Example 2: [input] → [output]
Now do the same for: [your input]"
```

**When:** Enforcing specific output formats (JSON schemas, PR descriptions, commit messages).

#### Role / Persona Prompting
Assign a specific identity to shape tone, depth, and priorities.

```
"You are the Senior Backend Engineer on the {{STUDIO_NAME}} team.
Your priorities: correctness, security, maintainability. 
You review code with the rigour of a production deployment."
```

**When:** All our `.claude/agents/*.md` files use this pattern — each agent has a defined role with explicit priorities and constraints.

#### Meta-Prompting
Use the AI to generate or refine the prompt itself.

```
"Here's the task: [task]. Help me write a system prompt for an agent 
that specialises in this, including: role, priorities, constraints, 
output format, and failure modes."
```

**When:** Building new agents. Bootstrapping new workflows.

### 5.2 System Prompt Architecture

A well-structured system prompt has distinct layers:

```
┌─────────────────────────────────────┐
│  1. IDENTITY                        │  Who the agent is, role, persona
│  2. CONTEXT                         │  Project background, stack, conventions
│  3. CAPABILITIES & TOOLS            │  What tools are available, how to use them
│  4. PRIORITIES & PRINCIPLES         │  What matters most (correctness > speed etc.)
│  5. CONSTRAINTS & NON-GOALS         │  What NOT to do, scope boundaries
│  6. OUTPUT FORMAT                   │  Expected format, style, language
│  7. FAILURE MODES                   │  How to handle ambiguity, errors, blockers
└─────────────────────────────────────┘
```

**Our pattern** (from `.claude/agents/*.md`):
```yaml
---
name: Senior Backend Engineer
model: claude-opus-4-8
description: "Specialises in NestJS, AWS Lambda, API design..."
---

[System prompt structured per the layers above]
```

### 5.3 Key Prompt Principles

**Be explicit, not implicit**
Agents don't infer intent well. If you want British English, say British English. If you want the PR description before the code, say so.

**Delimiters for structure**
Use `---`, triple backticks, or XML-style tags to separate instructions, context, and user input. This prevents the model from treating context as instruction.

**Constraints as guardrails**
List what the agent should NOT do. "Do not modify the database schema without an explicit migration file." "Never send external messages without confirmation."

**Output format is a first-class concern**
Specify format early: JSON shape, markdown structure, commit message template. Vague output format = unpredictable pipelines.

**Iterative refinement**
Prompts are not one-shot. Every Copilot review finding, every failed edge case, every "actually do X not Y" correction is a signal to tighten the prompt. Our retrospective skill captures these.

### 5.4 Our Prompt Templates

#### Explore / Discovery Prompt
```
You are [role]. Analyse the following request and produce a DESIGN.md covering:
1. Numbered decisions (DECISION-N: [title] — [choice] — [rationale])
2. Data shapes and API contracts
3. RBAC / permissions matrix (if applicable)
4. Numbered risks (RISK-N: [description] — [mitigation])
5. Acceptance criteria (15-25, numbered, testable)
6. Security scenarios

Context: [project context]
Request: [feature request]
```

#### Task Breakdown Prompt
```
Given DESIGN.md, produce PLAN.md:
- Wave structure (dependencies between tasks)
- AC↔Task matrix (which tasks satisfy which ACs)
- Enabling tasks as explicit Wave 1 items
- File-write matrix (flag shared-file conflicts)
- No implementation details — task boundaries + ACs only

Agents have autonomy within task boundaries. Focus on WHAT, not HOW.
```

#### Code Review Prompt
```
Review this PR as [role]. Check:
1. Does the code satisfy all ACs in PLAN.md?
2. Security: input validation, auth, SQL injection, XSS
3. Error handling: edge cases, null paths, timeouts
4. Performance: N+1 queries, missing indexes, payload size
5. Test coverage: are happy paths and failure modes tested?

Produce findings as numbered list with severity: CRITICAL / MAJOR / MINOR
```

---

## 6. Our Operating Framework (Kai + {{USER_NAME}})

How all of the above comes together day-to-day.

### 6.1 Session Startup Protocol

Every main session (Kai → {{USER_NAME}} direct):

```
1. SOUL.md          → who I am
2. USER.md          → who I'm helping  
3. memory/today.md  → what happened today
4. memory/yesterday.md → recent context
5. MEMORY.md        → long-term knowledge
```

Sub-agents and shared contexts: load SOUL.md + AGENTS.md only. Never MEMORY.md (privacy boundary).

### 6.2 Task Routing Decision Tree

```
Request arrives
      ↓
Quick answer / research → respond directly (Kai, current session)
      ↓
Code task (< 1 file, < 30 min) → Claude Code single agent
      ↓
Feature (multiple files, design needed) → Orchestration engine:
      → Studio Director (complex, client-facing, multi-pillar)
      → Delivery Orchestrator (clear spec, sprint mode)
      ↓
Infra / DevOps task → Senior DevOps + Terraform MCP
      ↓
Novel problem / research needed → spawn isolated sub-agent with research tools
```

### 6.3 Memory Maintenance Schedule

| Frequency | Action |
|---|---|
| Every session | Write to `memory/YYYY-MM-DD.md` — decisions, context, learnings |
| Every 2-3 days | Review daily notes, promote to `MEMORY.md` |
| Weekly | Retire stale MEMORY.md entries, review SELF_IMPROVEMENT_REMINDER |
| Per PR | Retrospective skill captures patterns, Copilot findings, lessons |

### 6.4 Agent Communication Pattern

```
{{USER_NAME}} → Kai (Slack/Webchat) — high-level intent, decisions, feedback
Kai → Claude Code agents (ACP) — scoped technical tasks with full context
Claude Code agents → each other (multi-agent) — parallel wave execution
All agents → MEMORY.md / daily notes — persistent learnings
```

### 6.5 Quality Gates

Every delivery goes through:
1. **Type-check + lint** (CI, pre-commit hook)
2. **Test suite** (Vitest, Jest — happy paths + failure modes)
3. **Copilot review** (real quality gate — 3+ bugs caught per PR historically)
4. **Retrospective** (pattern capture, pillar tagging, drift detection)

---

## 7. Reference: Tools by Job

| Job | Tools to Reach For |
|---|---|
| Research / Q&A | `web_search`, `web_fetch`, `memory_search` |
| Code review | Claude Code + Copilot review |
| Feature delivery | Orchestration engine (Delivery Orchestrator / Studio Director) |
| Infra provisioning | Senior DevOps + `terraform` MCP + `exec` |
| UI components | Senior Frontend + `shadcn` MCP + `context7` |
| API design | Senior Backend + `sequential-thinking` + `context7` |
| Memory / context | `memory_search`, `memory_get`, `read` daily notes |
| Browser tasks | `browser-automation` skill (Playwright) |
| Data in prod | `exec` (psql / prisma studio) via SSH or direct |
| Image generation | `image_generate` |
| Agent debugging | `sessions_history`, `subagents` list/steer/kill |

---

## 8. Evolution Notes

This document is a living framework. Update when:
- A new MCP server is added to our stack
- A new agent pattern proves itself in delivery
- A memory architecture upgrade is made (e.g., pgvector)
- Orchestration engine phases add new capabilities
- Prompt patterns are refined through retrospective findings

*The goal: every session, we're operating on a slightly better framework than the last.*

---

*Maintained by Kai 🌊 — {{STUDIO_NAME}} Agent Operating Framework v1.0*
