#!/usr/bin/env bash
# Runs the example calls from skills/exchangerates-dev/SKILL.md against the live API.
# Needs EXCHANGERATES_API_KEY. Prints one line per call; exits 1 if any call fails.
set -u
: "${EXCHANGERATES_API_KEY:?set EXCHANGERATES_API_KEY}"
B=https://api.exchangerates.dev
fail=0
check() { # name expected_success(true|false) expected_code(or -) method url [body]
  local name=$1 want=$2 code=$3 method=$4 url=$5 body=${6:-}
  local out
  if [ -n "$body" ]; then
    out=$(curl -s -m 30 -X "$method" "$url" -H "X-API-Key: $EXCHANGERATES_API_KEY" -H 'Content-Type: application/json' -d "$body")
  else
    out=$(curl -s -m 30 -X "$method" "$url" -H "X-API-Key: $EXCHANGERATES_API_KEY")
  fi
  local got
  got=$(printf '%s' "$out" | python3 -c 'import sys,json
j=json.load(sys.stdin); print(str(j.get("success")).lower(), (j.get("error") or {}).get("code","-"))')
  if [ "$got" = "$want $code" ]; then echo "ok   $name"; else echo "FAIL $name (got: $got)"; fail=1; fi
}
check "pair"            true  - GET  "$B/v1/rates/USD/EUR"
check "latest"          true  - GET  "$B/v1/rates/latest/USD?symbols=EUR,GBP"
check "convert"         true  - GET  "$B/v1/convert/USD/EUR/100"
check "historical"      true  - GET  "$B/v1/rates/historical/USD/2024-01-15?symbols=EUR"
check "timeseries"      true  - GET  "$B/v1/rates/timeseries/USD?symbols=EUR&start_date=2026-11-01&end_date=2026-11-20"
check "timeseries needs symbols" false invalid_request GET "$B/v1/rates/timeseries/USD?start_date=2026-11-01&end_date=2026-11-20"
check "fluctuation"     true  - GET  "$B/v1/rates/fluctuation?base=USD&symbols=EUR&start_date=2026-11-01&end_date=2026-11-20"
check "bulk"            true  - POST "$B/v1/convert/bulk" '{"conversions":[{"from":"EUR","to":"USD","amount":100},{"from":"GBP","to":"JPY","amount":50}]}'
check "crypto pair"     true  - GET  "$B/v1/crypto/rates/BTC/USD"
check "live"            true  - GET  "$B/v1/rates/live/USD?symbols=EUR"
check "metals refused"  false invalid_asset GET "$B/v1/rates/USD/XAU"
check "bad code"        false invalid_asset GET "$B/v1/rates/USD/ZZZ"
exit $fail
