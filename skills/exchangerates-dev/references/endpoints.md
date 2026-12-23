# Endpoints

All 19 operations, from https://exchangerates.dev/openapi.yaml (23 Dec 2026). Every call accepts `format` (`json`, `xml`, `csv`); rate and conversion calls also accept `decimal_places`. Parameters marked optional in the OpenAPI file are listed as such; **one is wrong**: on `/v1/rates/timeseries/{base}` the API requires `symbols` (the docs say so; the OpenAPI file says optional).

| Call | What it does | Parameters |
| --- | --- | --- |
| GET `/v1/assets` | Get all supported asset metadata |  |
| GET `/v1/rates/assets` | Get currency and reference asset metadata | `status` (optional) |
| GET `/v1/rates/latest/{base}` | Get latest currency/reference rates | `base`, `symbols` (optional) |
| GET `/v1/rates/live/{base}` | Get live FX rates | `base`, `symbols` (optional) |
| GET `/v1/rates/{base}/{quote}` | Get one currency pair | `base`, `quote` |
| GET `/v1/rates/historical/{base}/{date}` | Get historical currency/reference rates | `date`, `base`, `symbols` (optional) |
| GET `/v1/rates/timeseries/{base}` | Get a currency/reference time series | `base`, `symbols` (required, 1 to 10), `start_date`, `end_date` |
| GET `/v1/rates/fluctuation` | Compare currency/reference rates between two dates | `start_date`, `end_date`, `base`, `symbols` |
| GET `/v1/convert/{from}/{to}/{amount}` | Convert a currency amount | `from`, `to`, `amount`, `date` (optional) |
| GET `/v1/crypto/assets` | Get supported crypto-asset metadata |  |
| GET `/v1/crypto/latest/{quote}` | Get latest crypto prices | `quote`, `symbols` (optional) |
| GET `/v1/crypto/live/{quote}` | Get live crypto prices | `quote`, `symbols` (optional) |
| GET `/v1/crypto/rates/{asset}/{quote}` | Get one crypto pair | `asset`, `quote` |
| GET `/v1/crypto/historical/{asset}/{quote}/{date}` | Get one historical crypto value | `asset`, `quote`, `date` |
| GET `/v1/crypto/timeseries/{asset}/{quote}` | Get a crypto time series | `asset`, `quote`, `start_date`, `end_date` |
| GET `/v1/crypto/fluctuation` | Compare crypto prices between two dates | `start_date`, `end_date`, `quote`, `symbols` |
| GET `/v1/crypto/convert/{asset}/{quote}/{amount}` | Convert a crypto amount | `asset`, `quote`, `amount`, `date` (optional) |
| POST `/v1/convert/bulk` | Convert multiple currency amounts independently |  |
| POST `/v1/crypto/convert/bulk` | Convert multiple crypto amounts independently |  |
