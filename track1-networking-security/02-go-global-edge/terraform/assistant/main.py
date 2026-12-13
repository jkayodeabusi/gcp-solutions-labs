"""The lab's "AI shopping assistant": a tiny Cloud Run function that answers one shopper.

It stands in for the GPU-served model in the episode. What matters for the lesson is the response, not the model:
  - the answer is personal (the shopper's order number),
  - the question travels in the query string, as with a streamed GET (EventSource),
  - the origin marks it Cache-Control: private, no-store.
The X-Shopper header stands in for the signed session token. In the episode, Service Extensions verifies that token
at the edge; here the header is trusted, which is fine for a lab and never for production.
"""
import hashlib
import time

import functions_framework


@functions_framework.http
def assistant(request):
    question = request.args.get("q", "where is my order?")
    shopper = request.headers.get("X-Shopper", "anonymous")
    order = 40000 + int(hashlib.sha256(shopper.encode()).hexdigest(), 16) % 10000
    body = (
        f"Hi {shopper}. You asked: {question}\n"
        f"Your order {order} ships tomorrow to the address on your account.\n"
        f"Answered at {time.strftime('%H:%M:%S')} UTC by the fast model.\n"
    )
    headers = {"Content-Type": "text/plain; charset=utf-8", "Cache-Control": "private, no-store"}
    return body, 200, headers
