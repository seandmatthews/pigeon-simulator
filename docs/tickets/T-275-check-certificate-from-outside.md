# T-275 — Check that visitors over IPv4 get a valid certificate

- **Status:** proposed (needs a check from outside) · **Category:** platform · **Value (1-5):** 5 · **Risk (1-5):** 1
- **Depends on:** —
- **Refs:** adversarial review 2026-12-23 · `tools/deploy-web.sh`

## Why

**Unconfirmed.** On 2026-12-23, requests to `games.matthews.mx` over IPv4 from the owner's
PC got a self-signed certificate, which a browser would block. The box, over IPv6, got the
site normally. It may only be the home router answering its own address. If it is not, the
game is unreachable for anyone on IPv4.

## What

Load the site over IPv4 from outside the home network, for example a phone on mobile data
or an online TLS checker. If it fails, fix the port forward or certificate. If it passes,
close this ticket with the result.

## Acceptance criteria

- [ ] An IPv4 request from outside the network is recorded, showing the certificate issuer
- [ ] If broken: fixed, and checked again from outside
- [ ] The deploy script's final check tests IPv4 and IPv6 separately

## Verification

`curl -4 -vI https://games.matthews.mx/pigeon-simulator/` from an outside machine.
