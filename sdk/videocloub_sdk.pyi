"""Contrato del módulo que el intérprete aislado proporciona al plugin."""
from typing import Any, Literal, Protocol

VERSION: Literal[1]

class Context:
    permissions: frozenset[str]
    storage: dict[str, Any] | None
    library: list[dict[str, Any]] | None

    def sign(self, name: str, message: str) -> None: ...
    def request(self, operation: Literal["library.availability", "library.import", "playback.register",
                                         "ai.execute", "ai.rank", "jobs.status", "events.subscribe"],
                payload: dict[str, Any]) -> None: ...
    def service(self, action: str, payload: dict[str, Any]) -> None: ...

class Plugin(Protocol):
    def handle(self, context: Context, action: str, payload: dict[str, Any]) -> Any: ...
