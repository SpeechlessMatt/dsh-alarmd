---
name: dsh-alarmd
description: Use when working on the DSH alarmd wake bridge: registering DSH schedule deadlines with alarmd, requestDrive integration, plugin installation, or debugging the DSH-to-alarmd socket.
---

# dsh-alarmd

DSH Host plugin that bridges `dsh-schedule` to `alarmd`. It registers the next
future deadline on alarmd's client socket as `AT <wall_ms> notify`, and on
`DUE` calls `ctx.schedule.runtime.requestDrive()`.

This is a separate project from `alarmd`; alarmd is the service.

## Read next

| Task | File |
|---|---|
| Verification: mock, live alarmd, end-to-end | `references/verification.md` |
| Local and GitHub Actions releases | `references/releasing.md` |
| Roadmap and open-source checklist | `../../TODO.md` |

## Test

```sh
node --check index.js
node test/plugin.test.mjs
```

## Invariants

- Only `notify` is used; never `exec`/`signal`.
- The client socket must be reachable at `/run/alarmd/client.sock`; DSH runs as
  uid 1000 and alarmd's `client_gid` must match.
- `requestDrive()` is internal to DSH `0.2.2-rc.5`; check it after DSH upgrades.
- The plugin polls every 5 s; tasks created with less lead time may use DSH's
  own timer.
