---
id: "<feature>-design"
title: "<Feature> Design"
description: "<One or two sentences: how the feature is built.>"
applies_to: "<glob of the affected code>"
tags: ["design", "<feature>"]
last_updated: "YYYY-MM-DD"
---

# <Feature> Design

## Architecture Overview

<Components that change and why. Max six sentences.>

## Flowchart

```text
[Trigger] --> [Component A] --> [Component B]
                   |
                   v
              [Store]
```

## Components and Interfaces

| Component | Path | Change | Interface (signature) |
|---|---|---|---|
| <Name> | `<path>` | new / changed | `<signature>` |

## Data Models

```text
<Entity/DTO/table with fields and types. Migrations named here.>
```

## Correctness Properties

| Id | Property | Requirement | Test |
|---|---|---|---|
| P1 | <Invariant that a test can prove.> | R1 | `<test name>` |

## Error Handling Matrix

| Failure | Detection | Response | Requirement |
|---|---|---|---|
| <What fails> | <How we know> | <What the system does> | R2 |
