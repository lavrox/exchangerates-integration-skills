---
name: exchangerates-dev
description: Call the exchangerates.dev REST API correctly for exchange rates and crypto prices. Use it when code or an agent needs the latest, live, historical or time-series rate between currencies, a currency or crypto conversion, or needs to handle the API's key, errors and limits.
---

# exchangerates.dev API

exchangerates.dev is a REST API for exchange rates between fiat currencies and for crypto prices. Responses are JSON by default (XML and CSV with `?format=`).

Base URL: `https://api.exchangerates.dev` (HTTPS only)

Never invent a rate or quote one from memory. Call the API, and report the date that comes back with the number (`as_of`, or the date key on a time series). If a historical call lists a currency in `fallback_dates`, that currency's rate is from the earlier date shown there, not from the date you asked for; report that earlier date.

## Sign in

Send the key in the `X-API-Key` header. A free key is at https://exchangerates.dev/free-plan (commercial use permitted).

```bash
curl -s "https://api.exchangerates.dev/v1/rates/USD/EUR" -H "X-API-Key: $EXCHANGERATES_API_KEY"
```

- Also accepted: `Authorization: Bearer <key>` and `?api_key=<key>` (the query form only for quick tests, because URLs get logged).
- Read the key from an environment variable such as `EXCHANGERATES_API_KEY`. Never write a key into code, a commit, a log or a chat message.
- The API answers browser calls from any origin, but a key in browser code can be read by anyone. Keep keys on a server.

## Response shape

Success: `{"success": true, "data": { ... }}`. Failure: `{"success": false, "error": {"code": "...", "message": "..."}}`. Check the HTTP status, then `error.code` (the message wording can change). Most responses carry an `as_of` timestamp; a time series is keyed by date instead. **Bulk calls return HTTP 200 and `success: true` even when some items fail, so check each item's own `success` and `error.code`.**

## Calls you will use most

Currency codes are three letters in capitals (`USD`, `EUR`). Dates are `YYYY-MM-DD`. Currency history starts on 1980-01-02 (later for some codes).

| Need | Call |
| --- | --- |
| One pair, latest daily reference rate | `GET /v1/rates/{base}/{quote}` |
| Many rates from one base | `GET /v1/rates/latest/{base}?symbols=EUR,GBP` (omit `symbols` for all) |
| A rate on a past date | `GET /v1/rates/historical/{base}/{date}?symbols=EUR` |
| A range of days | `GET /v1/rates/timeseries/{base}?symbols=EUR&start_date=...&end_date=...` (**`symbols` is required**, 1 to 10 codes, at most 366 days) |
| Change between two dates | `GET /v1/rates/fluctuation?base=USD&symbols=EUR&start_date=...&end_date=...` (`symbols` required, 1 to 10 codes, at most 366 days) |
| Convert an amount | `GET /v1/convert/{from}/{to}/{amount}` (optional `?date=`) |
| Many conversions at once | `POST /v1/convert/bulk` with `{"date": "...", "conversions": [{"from": "EUR", "to": "USD", "amount": 100}]}` (1 to 100 items; each item succeeds or fails alone) |
| Live rates (normally 5 seconds behind the market; check the `freshness` field) | `GET /v1/rates/live/{base}?symbols=EUR` |
| List supported codes | `GET /v1/rates/assets` and `GET /v1/crypto/assets` |

Crypto has the same set under `/v1/crypto/...`: `latest/{quote}`, `rates/{asset}/{quote}`, `historical/{asset}/{quote}/{date}`, `timeseries/{asset}/{quote}`, `fluctuation`, `convert/{asset}/{quote}/{amount}`, `convert/bulk`, `live/{quote}`.

Examples (replace the key variable; all use the header):

```bash
# Latest EUR and GBP per USD
curl -s "https://api.exchangerates.dev/v1/rates/latest/USD?symbols=EUR,GBP" -H "X-API-Key: $EXCHANGERATES_API_KEY"

# 100 USD in EUR
curl -s "https://api.exchangerates.dev/v1/convert/USD/EUR/100" -H "X-API-Key: $EXCHANGERATES_API_KEY"

# USD to EUR over 20 days (symbols is required)
curl -s "https://api.exchangerates.dev/v1/rates/timeseries/USD?symbols=EUR&start_date=2026-11-01&end_date=2026-11-20" -H "X-API-Key: $EXCHANGERATES_API_KEY"

# Several conversions in one call
curl -s -X POST "https://api.exchangerates.dev/v1/convert/bulk" -H "X-API-Key: $EXCHANGERATES_API_KEY" -H "Content-Type: application/json" \
  -d '{"conversions":[{"from":"EUR","to":"USD","amount":100},{"from":"GBP","to":"JPY","amount":50}]}'

# A crypto price in USD
curl -s "https://api.exchangerates.dev/v1/crypto/rates/BTC/USD" -H "X-API-Key: $EXCHANGERATES_API_KEY"
```

## Things that go wrong

- **Daily versus live.** `latest` and `rates/{base}/{quote}` are daily reference values. `live` is a separate call, delayed by 5 seconds, and only some codes have it (otherwise `404 live_rate_not_supported`: use `latest`).
- **Retired currencies** (for example `DEM`, `FRF`) have history only. `latest` for them returns `404 rate_unavailable`.
- **Low-value base currencies.** Rates are rounded to 6 decimal places unless you ask for more, so VND, IRR or IDR as the base can come back with one or two significant digits. Add `decimal_places=12` when the base is a low-value currency or the rate will be stored.
- **Weekends and holidays.** A historical call for a day with no rate returns 200 with the most recent earlier rate and lists that earlier date in `fallback_dates`. A time series simply leaves such days out.
- **No data at all** for a date (for example before a currency's history starts) returns `404 historical_data_unavailable`. A historical call with several `symbols` fails as a whole if one of them has no data that day.
- **Precious metals are not supported.** `XAU` and `XAG` return `400 invalid_asset`.
- **Do not guess a code.** An unsupported code gives `400 invalid_asset`; list the codes first if unsure.

## Errors and limits

Common codes: `missing_api_key` and `invalid_api_key` (401), `invalid_request`, `invalid_asset`, `invalid_date`, `invalid_range`, `date_range_too_large`, `invalid_amount` (400), `rate_unavailable`, `historical_data_unavailable`, `live_rate_not_supported` (404), `unsupported_format` (415), `rate_limit_exceeded` (429), `live_feed_unavailable` (503).

- Every successful call counts as one request, however much data it returns. A time series is one request. A bulk call counts one per item that succeeds. **A call that returns an error never counts.**
- The daily quota depends on the plan and resets at 00:00 UTC. Every key also has a burst limit of 1,000 requests a minute. Both return `429 rate_limit_exceeded`; the message says which. After a burst 429, wait about a minute. After a daily 429, wait for the next UTC day or upgrade.
- On a 5xx or `live_feed_unavailable`, retry a few times with a short, growing wait, then stop and report the failure. A 503 can come back as an HTML page rather than JSON, so do not assume the body parses. On any 4xx other than 429, fix the request; do not retry it unchanged.

More detail: [references/endpoints.md](references/endpoints.md) and [references/errors-and-limits.md](references/errors-and-limits.md). Full documentation: https://exchangerates.dev/docs/ and https://exchangerates.dev/llms-full.txt. Plans and prices change; read https://exchangerates.dev/pricing.txt instead of quoting numbers from this file.
