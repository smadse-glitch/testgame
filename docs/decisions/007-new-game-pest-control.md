# 007 · Replace "Are you Square?" with a side-view pest-control game

- **Date:** 2026-11-15
- **Decided by:** Sune
- **Status:** Accepted

## Question

What game do we build next? "Are you Square?" was only a placeholder (moving squares, plus online two-player).

## Options considered

- **Keep "Are you Square?" and grow it:** no clear game in it; it was there to prove the setup works.
- **A new game, built in a new repo as "the real game":** what `docs/PLAN.md` describes, but it delays building.
- **A new game, built here as our learning game** (chosen): we learn the workflow on a game we actually want to make.

## Decision

- "Are you Square?" is retired. The square game goes when we start building.
- Our learning game is a side-view pest-control game, described in [docs/CONCEPT.md](../CONCEPT.md): a low-budget intergalactic exterminator protects a customer's home, and the customer, from an endless stream of alien insects, Lemmings-style.
- We build it in this repo.
- The online connection from decision 006 (Supabase, lobby, join codes) is kept in the repo for a later multiplayer mode, but isn't part of the first prototype.

## Why

Sune wants a game we care about. A side view and Lemmings-style indirect control make it different from the many top-down tower defense games. Starting with simple shapes keeps the first step small.

## Revisit if

- The first prototype isn't fun with simple shapes.
- Maik disagrees with the idea or with building it in this repo.
- It grows too big to finish as a learning game. Then we may move it to its own repo as "the real game", as `docs/PLAN.md` describes.
