# Errors and limits

Copied on 23 Dec 2026 from https://exchangerates.dev/docs/errors/ and https://exchangerates.dev/docs/rate-limits/. If this differs from the live docs, the live docs win.

## Error codes

Source: https://exchangerates.dev/docs/errors/

> Every exchangerates.dev error code with its HTTP status, what it means, whether it counts as a request, and when to retry. Includes bulk item errors.

When a request fails, the API returns an HTTP error status and a JSON body with `success` set to `false`. If you asked for XML or CSV with `format`, the error comes back in that format too.

```json title="Error envelope"
{
  "success": false,
  "error": {
    "code": "invalid_asset",
    "message": "The requested currency asset ZZZ is not supported."
  }
}
```

| Field | Type | Meaning |
| --- | --- | --- |
| `success` | boolean | Always `false` for an error. |
| `error.code` | string | A stable code you can test for in your program. |
| `error.message` | string | A sentence for people. The wording can change, so do not test for it. |

Check the HTTP status first, then `error.code`.

### Error codes

A call that returns an error never counts as a request. A 400 or 404 error still counts toward the burst limit. See [Rate limits and requests](https://exchangerates.dev/docs/rate-limits/#burst-limit).

Where the status says "observed", we have seen the API return it in our testing. Where it says "per the contract, not yet observed", the contract defines it but we have not triggered it.

| `code` | HTTP status | Meaning | Counts as a request |
| --- | --- | --- | --- |
| `invalid_request` | 400 (observed) | A required parameter is missing or a value is malformed, for example no `symbols` on a currency time series or fluctuation call, or a bulk request without 1 to 100 items. | No |
| `invalid_asset` | 400 (observed) | A currency code or crypto symbol is not supported. You get this error for that code even when another code in the request is retired or has no live or latest price. That includes the base and the quote. | No |
| `invalid_date` | 400 (observed) | A single date (a historical call, or `date` on a convert or bulk call) is not in `YYYY-MM-DD` form, is in the future, or, on a currency call, is before 1980 (for example 1979-12-31). Time series and fluctuation calls use `invalid_range` instead. | No |
| `invalid_range` | 400 (observed) | On a time series or fluctuation call: `start_date` or `end_date` is missing, is not in `YYYY-MM-DD` form, or is in the future; on a currency call, `start_date` is before 1980; or `end_date` is before `start_date`. | No |
| `date_range_too_large` | 400 (observed) | A time series or fluctuation range is longer than 366 calendar days. | No |
| `invalid_amount` | 400 (observed) | The amount is zero, negative, not a number, or has an exponent beyond 30. On a bulk item, a missing amount gives this code too. | No |
| `missing_api_key` | 401 (observed) | No API key was sent. | No |
| `invalid_api_key` | 401 (observed) | The key was sent but is not valid. | No |
| `missing_entitlement` | 403 (per the contract, not yet observed) | The account does not have access to what the request needs. | No |
| `live_rate_not_supported` | 404 (observed) | A live rate was asked for a currency or asset that has no live feed. Use a latest call instead. | No |
| `rate_unavailable` | 404 (observed) | No latest rate or price is available, for example because a currency code is retired, or a crypto asset is delisted or has no stored price. | No |
| `historical_data_unavailable` | 404 (observed) | No stored value exists for the date you asked for. | No |
| `unsupported_format` | 415 (observed) | `format` is not `json`, `xml` or `csv`. | No |
| `rate_limit_exceeded` | 429 (observed) | A usage limit was exceeded. See [Rate limits and requests](https://exchangerates.dev/docs/rate-limits/). | No |
| `internal_error` | 500 (per the contract, not yet observed) | An unexpected error on our side. | No |
| `service_unavailable` | 503 (per the contract, not yet observed) | A required service is temporarily unavailable. | No |
| `live_feed_unavailable` | 503 (observed) | The live feed is temporarily unavailable. | No |

Some codes appear only on some endpoints. Each endpoint page lists the errors it can return.

### Examples

A currency code that is not supported:

```http title="Request"
GET /v1/rates/USD/ZZZ
```

```json title="Response, HTTP 400"
{
  "success": false,
  "error": {
    "code": "invalid_asset",
    "message": "The requested currency asset ZZZ is not supported."
  }
}
```

A date in the future:

```http title="Request"
GET /v1/rates/historical/USD/2030-01-15?symbols=EUR
```

```json title="Response, HTTP 400"
{
  "success": false,
  "error": {
    "code": "invalid_date",
    "message": "Date must not be in the future."
  }
}
```

A time series range of more than 366 days:

```http title="Request"
GET /v1/rates/timeseries/USD?start_date=2025-11-23&end_date=2026-11-24&symbols=EUR
```

```json title="Response, HTTP 400"
{
  "success": false,
  "error": {
    "code": "date_range_too_large",
    "message": "Date ranges may contain at most 366 calendar days."
  }
}
```

No stored value for the date:

```http title="Request"
GET /v1/rates/historical/USD/1990-01-02?symbols=EUR,GBP,JPY,AUD
```

```json title="Response, HTTP 404"
{
  "success": false,
  "error": {
    "code": "historical_data_unavailable",
    "message": "Historical rates are not available for the requested date."
  }
}
```

When you list several `symbols` on a historical call and one of them has no data on that date, the whole request returns this 404. Remove that symbol or choose a later date.

A format that is not supported:

```http title="Request"
GET /v1/rates/USD/EUR?format=yaml
```

```json title="Response, HTTP 415"
{
  "success": false,
  "error": {
    "code": "unsupported_format",
    "message": "format must be json, xml, or csv."
  }
}
```

### Errors inside a bulk conversion

A bulk conversion handles each item on its own. If one item fails, the request still returns HTTP 200 and the other items are converted. Each item has its own `success` flag. A failed item carries an `error` object with a `code` and a `message`, and it does not count as a request. A failed item can leave out `amount`. A failed crypto bulk item includes it only when the amount itself was valid. A currency bulk item leaves it out when it was missing or not a number.

These are the codes a failed bulk item can have:

| `code` | Meaning |
| --- | --- |
| `invalid_request` | Listed in the contract. Not seen on an item in our tests. |
| `invalid_asset` | A currency code or crypto symbol in the item is missing or not supported. |
| `invalid_amount` | The amount is missing, zero, negative, not a number, or has an exponent beyond 30. |
| `rate_unavailable` | No rate is available for the item. |
| `historical_data_unavailable` | No stored value exists for the date. |
| `internal_error` | An unexpected error on our side. |
| `service_unavailable` | A required service is temporarily unavailable. |
| `rate_limit_exceeded` | A usage limit was exceeded, for example the burst limit was reached part-way through the call. |

In this sample request the second item uses a currency code that does not exist. The request was `POST /v1/convert/bulk` with this body:

```json title="Request body"
{"conversions":[{"from":"USD","to":"EUR","amount":10},{"from":"USD","to":"ZZZ","amount":5},{"from":"GBP","to":"JPY","amount":1}]}
```

```json title="Response, HTTP 200"
{
  "success": true,
  "data": {
    "as_of": "2026-12-15T00:00:00Z",
    "conversions": [
      {
        "success": true,
        "from": "USD",
        "to": "EUR",
        "amount": 10,
        "rate": 0.931700,
        "result": 9.317000
      },
      {
        "success": false,
        "from": "USD",
        "to": "ZZZ",
        "amount": 5,
        "error": {
          "code": "invalid_asset",
          "message": "The requested currency asset ZZZ is not supported."
        }
      },
      {
        "success": true,
        "from": "GBP",
        "to": "JPY",
        "amount": 1,
        "rate": 207.819250,
        "result": 207.819250
      }
    ]
  }
}
```

Read `as_of` only when at least one item succeeded.

A request with fewer than 1 or more than 100 items is rejected as a whole with HTTP 400 and the code `invalid_request`.

### Server errors and HTTP 503

A 5xx status means the problem is on our side, not in your request. Treat any 503 as temporary and retry it. Our own 503 responses are JSON errors in the envelope above. A 503 can also come back as a plain HTML page, for example when no server is ready. Do not parse a 503 body as JSON without checking first.

### When to retry

| Status | Retry? |
| --- | --- |
| 400 | No. Fix the request first. The same request fails again. |
| 401 and 403 | No. Fix your key or your access first. |
| 404 | No. The data does not exist for that request. Change the request. |
| 415 | No. Use `json`, `xml` or `csv`. |
| 429 | Yes, after waiting. See [Rate limits and requests](https://exchangerates.dev/docs/rate-limits/) for how long. |
| 500 | Yes, a few times, with a growing wait. |
| 503 | Yes, after waiting. Wait a few seconds and try again, and wait longer after each failed try. |

Do not retry in a tight loop.

## Rate limits and requests

Source: https://exchangerates.dev/docs/rate-limits/

> How exchangerates.dev counts requests, what never counts, how time series and bulk conversions are counted, and what the 429 error means.

Every successful call counts as one request, however much data it returns. Your plan's daily quota is a number of requests. Where you see the word "credit", one credit is one request. This page explains what counts, what never counts, and what happens when you reach a limit.

Your account has two limits: a daily quota, which depends on your [plan](https://exchangerates.dev/pricing), and a burst limit, which is the same on every plan. The daily quota numbers are on https://exchangerates.dev/pricing.txt.

### How requests are counted

- Every successful call counts as one request, however much data it returns.
- A time series counts as one request: up to 366 days and 10 currencies, or one crypto asset.
- A bulk conversion is counted per conversion. Each conversion that succeeds counts as one request. A conversion that fails does not count.
- A call that returns an error never counts as a request.
- Responses do not show how many requests you have used.

All endpoints are available on every plan, so a latest call, a historical call and a single conversion each count as one request.

### What never counts

These calls never count as a request:

- Any call that returns an error, including a wrong key (401), a missing key, a bad input (400), a limit that was exceeded (429) and a server error (5xx).
- A call for data that does not exist, such as `historical_data_unavailable` or `rate_unavailable`.
- A failed item inside a bulk conversion, even when the other items succeed.

A call that fails with a 400 or 404 still counts toward the burst limit. See [Burst limit](https://exchangerates.dev/docs/rate-limits/#burst-limit).

### Bulk conversions

A bulk call holds 1 to 100 items. The call runs each item on its own and returns a result or an error for every item, in the order you sent them. You are counted for the conversions that succeed. A bulk call with 100 conversions where 97 succeed counts as 97 requests.

See [Errors](https://exchangerates.dev/docs/errors/) for the item error codes.

### Daily quota

Your account has a daily quota. It resets at the end of the UTC day, at 00:00 UTC.

### Burst limit

Each API key can make up to 1,000 requests a minute. The limit is the same on every plan. At that rate, one key can make at most 1.44 million requests a day, which is the practical ceiling for a single key.

The burst limit counts more than the daily quota does:

- A call that fails with a bad input (400), or because the data does not exist (404), counts toward the burst limit. It still does not count as a request.
- In a bulk conversion, each conversion that succeeds counts toward the burst limit. A bulk call in which every conversion fails counts once.
- If the burst limit is reached part-way through a bulk call, the call still returns HTTP 200. The conversions that did not fit fail with the item code `rate_limit_exceeded`. Send them again after a short wait.

The limit covers a moving 60-second window. A call stops counting 60 seconds after you made it.

### When you reach a limit

When a limit is exceeded, the API returns HTTP 429 with the code `rate_limit_exceeded`. The same code is used for both limits.

| Limit | `message` (for example) | What to do |
| --- | --- | --- |
| Daily quota | `Daily request quota exceeded. Try again tomorrow or upgrade your plan.` | Wait for the next UTC day. |
| Burst limit | `Burst rate limit exceeded. Slow down and retry in a minute.` | Slow down and retry after about a minute. |

If automatic upgrade is on, requests over the daily limit can still get a 429 for a short time until the new plan applies. If it is off, the 429 lasts until 00:00 UTC.

The body looks like the error envelope on the [Errors](https://exchangerates.dev/docs/errors/) page:

```json title="Response, HTTP 429"
{
  "success": false,
  "error": {
    "code": "rate_limit_exceeded",
    "message": "Burst rate limit exceeded. Slow down and retry in a minute."
  }
}
```

The API does not send headers that report your remaining quota or a wait time. The `message` tells a person which limit was hit. The wording can change, so your code should treat any 429 as: wait, then retry.

### Good habits

- Ask only for what you need. Use `symbols` to list the currencies you want.
- Use a bulk conversion for many conversions instead of many single calls.
- Store a daily rate in your own system if you use it many times a day. A latest rate can change at any hour, so fetching it once an hour is enough.
- On a 429, wait before you retry. Do not retry in a tight loop.
