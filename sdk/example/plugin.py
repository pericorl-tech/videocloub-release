from videocloub_sdk import Context


class Counter:
    def handle(self, context: Context, action: str, payload: dict):
        if context.storage is None or action not in ("read", "increment") or payload:
            raise ValueError("Petición inválida.")
        count = context.storage.get("count", 0)
        if action == "increment":
            count += 1
            context.storage["count"] = count
        return count
