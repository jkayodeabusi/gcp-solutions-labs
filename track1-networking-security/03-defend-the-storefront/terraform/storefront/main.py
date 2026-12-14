"""The lab's storefront: one Cloud Run function behind the global load balancer.

  /              the shop page. It loads the Fraud Defense (reCAPTCHA) script with the session-token key, which sets
                 the recaptcha-ca-t cookie that Cloud Armor reads inline at the edge.
  /search?q=     the search box (the WAF's SQL-injection target)
  /checkout      the limited-stock checkout (the bots' target)
  /api/prices    the price API, one page at a time (the scrapers' target)
"""
import html
import json
import os

import functions_framework

SESSION_KEY = os.environ.get("SESSION_SITE_KEY", "")
STOCK = 500

PAGE = """<!doctype html><html><head><meta charset="utf-8"><title>Holiday sale</title>
<script src="https://www.google.com/recaptcha/enterprise.js?render={key}&waf=session" async defer></script>
<style>body{{font-family:sans-serif;max-width:640px;margin:40px auto;color:#10284A}}a,button{{font-size:18px}}</style></head>
<body><h1>Holiday sale: doors open at nine</h1>
<p>A Fraud Defense session token is set on this page (cookie <code>recaptcha-ca-t</code>). Cloud Armor reads it at the edge.</p>
<form action="/search"><input name="q" placeholder="search"><button>Search</button></form>
<p><a href="/checkout">Checkout: limited stock</a></p>
<p><a href="/api/prices?page=1">Price API, page 1</a></p></body></html>"""


@functions_framework.http
def store(request):
    path = request.path.rstrip("/") or "/"
    if path == "/":
        return PAGE.format(key=html.escape(SESSION_KEY)), 200, {"Content-Type": "text/html"}
    if path == "/search":
        q = html.escape(request.args.get("q", ""))
        return f"<p>Results for <b>{q}</b>: 0 items.</p>", 200, {"Content-Type": "text/html"}
    if path == "/checkout":
        return "Order placed. One item reserved.\n", 200, {"Content-Type": "text/plain", "Cache-Control": "no-store"}
    if path == "/api/prices":
        page = max(1, int(request.args.get("page", "1") or 1)) if request.args.get("page", "1").isdigit() else 1
        items = [{"sku": f"SKU-{(page - 1) * 20 + i:05d}", "price": round(9.99 + ((page * 7 + i * 13) % 300), 2)} for i in range(20)]
        return json.dumps({"page": page, "items": items}), 200, {"Content-Type": "application/json"}
    return "Not found\n", 404, {"Content-Type": "text/plain"}
