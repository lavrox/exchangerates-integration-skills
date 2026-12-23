# exchangerates.dev agent skills

An agent skill that teaches AI coding tools (Claude Code, Cursor, Codex and others) to call the [exchangerates.dev](https://exchangerates.dev) API correctly: sign-in, the main calls, errors, limits and the mistakes people make.

exchangerates.dev is a REST API for exchange rates between fiat currencies and for crypto prices, with a free plan (1,000 requests a day). Built and run by [Lavrox](https://lavrox.com).

## Install

```bash
npx skills add lavrox/exchangerates-integration-skills
```

You need an API key: https://exchangerates.dev/free-plan. Put it in the `EXCHANGERATES_API_KEY` environment variable. The skill tells the agent to send it in the `X-API-Key` header and never to write it into code.

## What is inside

- `skills/exchangerates-dev/SKILL.md`: the skill itself.
- `skills/exchangerates-dev/references/`: all 19 endpoints, and the error codes and limits.
- `scripts/smoke.sh`: runs every example in the skill against the live API (needs a key).

## Check the examples yourself

```bash
EXCHANGERATES_API_KEY=your-key ./scripts/smoke.sh
```

## Licence

MIT. See [LICENSE](LICENSE). Documentation: https://exchangerates.dev/docs/
