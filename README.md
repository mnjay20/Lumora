# 🌌 Lumora
### Build Your Universe. Discover Your Next Step.

Lumora is an interactive, AI-powered gaming experience built around a personalized virtual universe. It combines a Godot-based game client, backend services, and a centralized AI layer featuring Lumi, the player's AI companion.

The project focuses on building an immersive environment where gameplay and AI-driven interactions work together.

---

## 🏗️ Project Architecture

Lumora follows a modular architecture with three primary components:

- **Game Client:** A Godot-based application responsible for rendering the world, player interactions, gameplay mechanics, and UI.
- **Backend Services:** Handles authentication, player data, game state, persistence, and communication between system components.
- **Lumi AI Layer:** Manages AI orchestration, conversations, contextual understanding, memory, and personalized interactions.

Shared contracts and infrastructure support communication and consistency across these components.

---

## 🚀 Development Roadmap

Development is organized into focused Agile sprints, with each sprint establishing the foundation for subsequent implementation.

### Sprint 1 — Exploration & Foundation
**Status: ✅ Completed**

**Goal:** Understand the technologies, establish a shared understanding of Lumora's lore, and develop an initial simplified system architecture.

Key objectives:
- Explore and understand the technologies involved.
- Understand Lumora's lore, world, gameplay, and overall vision.
- Identify the major system components and their responsibilities.
- Develop a simplified high-level architecture.

### Sprint 2 — Architecture & Prototyping
**Status: Completed

**Goal:** Establish the overall system architecture and validate important technical decisions through prototyping.

Key objectives:
- Design the overall system architecture.
- Define communication boundaries between components.
- Collect and organize game sprites and visual assets.
- Prototype architectural patterns and technical approaches.
- Validate selected patterns before integrating them into the main implementation.

### Sprint 3 — Core Implementation
**Status: In Progress**

**Goal:** Establish the foundational authentication and communication systems while bringing the first playable experience to life.

Key objectives:
- Implement authentication using the access-token and refresh-token pattern.
- Establish communication between the Godot client and Lumi AI layer.
- Complete the first iteration of the Intro World.
- Prototype keyword-based search functionality.

---

## 📁 Repository Structure

```text
Lumora/
├── apps/
│   └── game/             # Godot game client
│
├── services/
│   ├── backend/          # Backend services
│   └── ai/               # Lumi AI layer
│
├── packages/
│   ├── contracts/        # Shared API and event contracts
│   └── shared-config/    # Shared configurations
│
├── infrastructure/       # Deployment and infrastructure
│
├── docs/                 # Technical and design documentation
│
├── Lumora-ai-v1/         # AI application
│
└── docker-compose.yml
```

---

## 🎯 Development Philosophy

Lumora is being developed incrementally, prioritizing architectural clarity and technical validation before large-scale implementation.

Each sprint aims to:
- Establish clear technical foundations.
- Validate architectural decisions through prototypes.
- Maintain modularity and separation of responsibilities.
- Build toward an integrated and scalable experience.

---

**Lumora — Build Your Universe. Discover Your Next Step.**
| Version Control          | Git, GitHub                |
| Methodology              | Agile / Scrum              |

---
