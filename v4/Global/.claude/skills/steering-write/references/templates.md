# Steering Document Templates

Each document starts with this frontmatter. Copy it exactly and replace only the text in `<>`. Keep the quotes, the field order, the inline `tags` array, and the blank line after the closing `---`. In dual-file mode, both files get the same bytes.

```text
---
id: "<kebab-case-id>"
title: "<Human Readable Title>"
description: "<one or two sentences>"
applies_to: "<glob-or-path>"
tags: ["<kebab-tag>"]
last_updated: "YYYY-MM-DD"
---

# <Heading from the template below>
```

Use these `##` sections. Omit a section only if the user confirms it does not apply.

## product (`.steering/product`)

`# Product: <Name>` — Overview and Business Context / Core Operational Domains / External System Boundaries / Key Workflows and User Personas / Non-Negotiable Business Rules

## tech (`.steering/tech`)

`# Tech Stack` — Backend / Frontend / Database and Persistence / Infrastructure and Messaging / Testing Frameworks and Tooling / Build and Common Commands

## structure (`.steering/structure`)

`# Project Structure` — Repository Root / Backend Projects and Solution Membership / Feature Structure and Slice Patterns / Infrastructure and Shared Core Layout / Frontend Monorepo Structure / Key Directory and Naming Conventions

## architecture (`.steering/architecture`)

`# System Architecture` — System Overview and Style / High-Level Architecture Diagram / Service Inventory and Ports / Service Communication Patterns / Data Architecture and DbContext Strategy / Cross-Cutting Concerns (Auth, Jobs, Logs) / Deployment and Infrastructure Strategy

## vision (`.steering/vision`)

`# Architectural Vision and Migration Plan` — Vision and Objectives / Current State vs Target State / Migration Stages and Roadmap / Compatibility and Deprecation Policy / Success Criteria and Guardrails

## project (`.steering/projects/<scope>/<scope>`)

`# <Scope> — Project Steering Rules` — Purpose / Project Layout / Key Domain Concepts and Lifecycles / Data Sources and DbContext Usage / Background Jobs and Scheduler / External Connectors and Configurations / Conventions and Known Constraints

## project-architecture (`.steering/projects/<scope>/<scope>-architecture`)

`# <Scope> — Architecture Document` — System Purpose / Core Domain Model and Lifecycles / State Machine Architecture / Execution Pipelines / Integration Architecture / Technical Debt and Refactoring Roadmap

## project-tech (`.steering/projects/<scope>/<scope>-tech`)

`# <Scope> — Technical Standards` — Runtime and Frameworks / Project Dependencies / Configuration and Environment / Build and Test Commands / Persistence and Integration Technologies / Project-Specific Engineering Constraints

## external (`.steering/externals/<scope>/<scope>-glossary`)

`# <Service> Glossary — Raw SQL and Integration Reference` — Access Pattern and Connection Contexts / Czech -> English Term Mapping / Table Reference and Schema Layout / Canonical Join Patterns / Query Conventions and Magic Values / Repository Mapping
