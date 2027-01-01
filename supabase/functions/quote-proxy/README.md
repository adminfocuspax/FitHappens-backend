# quote-proxy

Daily quote with a built-in fallback. The frontend's old quote service was
unreachable (expired certificate), and the app ships built-in lines; this is
the named replacement: one cacheable endpoint, same shape, never an outage.

Set `QUOTE_UPSTREAM` to forward to a live provider when one is chosen;
without it (or when upstream fails) the function answers a deterministic
built-in line for the day.
