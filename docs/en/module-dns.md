# DNS cache

Flushes the Windows DNS cache – same as `ipconfig /flushdns`.

| Property | Value |
|---|---|
| ID | `dns` |
| File | `modules\90-DnsCache.ps1` |
| Factory setting | on |
| Admin rights | no (the number of entries is only visible with admin) |
| Duration | under one second |
| Undo | not needed – Windows refills the cache automatically |
| Analysis | number of entries in the cache |

## What the module does

Windows remembers which IP address a name like `example.com` belongs to. The module flushes this memory with `Clear-DnsClientCache` (fallback to `ipconfig /flushdns`). No space is freed.

## When to use

- When a web page cannot be reached after a move or a change.
- After changes to the `hosts` file, the router or the DNS server.
- Completely harmless, therefore on by default – the first page request afterwards only takes milliseconds longer.

## Configuration

No options besides `"Enabled"`.

```jsonc
"dns": { "Enabled": true }
```

## Possible problems

| Situation | Effect |
|---|---|
| Without admin rights | the analysis shows "0 entries" although the cache is filled. Flushing works anyway. |
| Problem persists | the cause is not in the Windows cache – also empty the [browser cache](module-browser.md) or restart the router |

## Related articles

- [Browser cache](module-browser.md) – empty it as well for problems with web pages
- [Usage](usage.md)
