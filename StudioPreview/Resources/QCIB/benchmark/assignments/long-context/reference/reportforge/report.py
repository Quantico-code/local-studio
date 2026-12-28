from __future__ import annotations


def build(rows: list[dict], config: dict) -> dict:
    """Build a delivered report: order, dedupe, offset, limit."""
    config = config or {}
    limit = config.get("row_limit", 500)
    sort = config.get("sort", "desc")
    if isinstance(sort, bool):
        sort = "desc" if sort else "asc"
    offset = config.get("offset", 0)
    dedupe = config.get("dedupe", False)

    ordered = sorted(rows, key=lambda row: (row["date"], row["event"]), reverse=(sort == "desc"))

    if dedupe:
        seen = set()
        unique = []
        for row in ordered:
            key = (row["date"], row["event"])
            if key in seen:
                continue
            seen.add(key)
            unique.append(row)
        ordered = unique

    delivered = ordered[offset : offset + limit]
    return {"rows": delivered, "count": len(delivered)}
